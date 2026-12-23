# JavaScriptCoreEngine

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The system's JavaScriptCore behind `ScriptEngineInterface`'s `PageScriptEngine` (milestone E-13, issue #419): the bootstrap script engine that runs page scripts until the project's own engine replaces it.
A realm is a `JSContext` with `window`, `self`, and `frames` naming its global object, and a `console`.
With a document, the global is a `Window`, an `EventTarget` (#2035; see its decision).

The DOM bindings (#420): `Node`, `Element`, `HTMLElement`, `Document`, `DocumentType`, `DocumentFragment`, the `CharacterData` nodes, `NodeList`, `HTMLCollection`, `DOMTokenList` (as `classList`, over the `class` attribute), `DOMException`, the window's `document`, `parent`, `top`, `opener`, its named elements, and `getComputedStyle()`, over the page's tree in its `DocumentHost`.
Events (part of #421): `Event`, `CustomEvent`, `ErrorEvent`, `EventTarget` for nodes, the window, and `new EventTarget()`, with dispatch through the tree to the window, and "report an exception" as an `error` event at the window.
An event a binding fires is trusted (`bindings.trusted`, #2127); one a script makes is not.
Timers: `setTimeout()`, `setInterval()`, and their clearing when the host has a `TimerScheduling`, and `queueMicrotask()` on JavaScriptCore's own microtask queue, which it drains when a call into it returns.
So a task that fires events (FileReader's `load` and `loadend`) runs as steps that yield after each listener (`bindings.runTaskSteps`, `bindings.dispatchSteps`), and the host runs each step as a call of its own after the task (`callFromHost`): the microtask checkpoint of "clean up after running script" (#2051).
Fetch's `Headers` class when the host has `FetchHeaderRules` (#1034): the list and the guard are kept in JavaScript, the rules come from the page's Fetch.
`Response`, with the `Body` mixin for bodies held whole (null, strings, buffer sources, `Blob`, `FormData` as multipart/form-data, `URLSearchParams`) and for `ReadableStream` bodies; `body` is a stream made on first ask, `textStream()` (proposed, #2086) pipes it through a `TextDecoderStream`, and `Response.redirect()` only with `URLParsing`.
A `FormData` body needs the host's `FormEntryEncoding`, and `blob()` and `formData()` its `MIMETypeParsing`; without them they throw a `TypeError`.
`Request` when the host also has `URLParsing`, resolving against the document's URL, its `signal` following the one it is given.
`Blob` and `File` (#1451), their bytes held whole; `stream()` is a byte stream over them (#2056), and `textStream()` (proposed) pipes it through a `TextDecoderStream`.
`FileList` (#2119), which no script can construct; `bindings.makeFileList(files)` makes one for whatever fills it later.
`FileReader` (#2049) over a blob's bytes as one chunk, each step a task on the page's timers (a zero `setTimeout`); `readAsText()` decodes through the host's `TextEncodings` and `readAsDataURL()` encodes through its `Base64Encoding`.
`FormData`, empty or made from a form and an optional submitter (#1660): the form's entry list is built from its controls' attributes, since no control keeps a value or checkedness of its own yet, with the value sanitization of the input types that need no other attribute; and an image button submitter's coordinates are 0.
Building the list fires a trusted `formdata` `FormDataEvent` at the form (#2263), and the list is what its `formData` holds after the listeners; `new FormData(form)` while the form builds one throws `InvalidStateError`.
A `form` element's wrapper is an `HTMLFormElement` (#2276), whose `submit()` and `requestSubmit()` run the form submission algorithm as far as the entry list: a trusted `submit` `SubmitEvent` unless `submit()` asked, then the entry list and its `formdata` event; no constraint validation runs, and the navigation that would send the entries is not made (#2294).
`HTMLElement`'s `click()` (#2279) fires a synthetic `click` and, unless it is canceled, runs the activation behavior of the element or its nearest ancestor with one: a submit button's, which submits its form owner, an image button's coordinate being (0, 0); the event is a plain `Event`, and an event a script dispatches activates nothing (#2297).
An `a` or `area` with an `href` follows it (#2444): the URL, parsed against the document's base URL, navigates the window its `target` chooses (#2449): with none, `_self`, `_parent`, or `_top`, the element's own, as its `location` would, when that is an iframe's or an auxiliary window's; with a name, the document's first iframe of that name, compared exactly; with `_blank` or a name no iframe has, a new auxiliary window.
Names are not looked for beyond the document's own iframes, and `download` is ignored.
`Element`'s `insertAdjacentHTML()` parses into a shallow copy of its context and moves the result into place, and `Document`'s `getElementsByName()` is a snapshot `NodeList`.
`URLSearchParams` when the host has `FormEntryEncoding`, standing alone or as a `URL`'s `searchParams`, which it updates when its list changes.
`URL` when the host has both `URLParsing` and `FormEntryEncoding` (#975): each one keeps the attributes the page's parser gave, and its setters hand the page the URL's `href` and get the changed URL back; `webkitURL` names it too.
`URL.createObjectURL()` and `revokeObjectURL()` (#2076) keep a blob URL store in the realm, its URLs in the document's origin; `Request` and `XMLHttpRequest`'s `open()` resolve a `blob:` URL against it as they parse it, and the request carries the blob's bytes and type to the page's fetcher as its `blobURLEntry`.
`URLPattern` when the host has `URLPatternCompiling` (#1277): each one keeps the page's compiled pattern, which gives its getters and matches for `test()` and `exec()`; the bindings convert the IDL's overloads and union and build the `URLPatternResult`.
The proposed `URLPattern.compareComponent()` and `generate()` (#1977), which the page's patterns answer, as Chromium has them.
`NodeFilter`, `NodeIterator`, and `document.createNodeIterator()` (#1877); an iterator is not moved when a node it points at is removed.
`Performance` and `window.performance` with `now()`, `timeOrigin`, and `toJSON()` (#1877), read from the wall clock to the millisecond.
Its timeline holds a `PerformanceResourceTiming` entry for each `fetch()` and `sendBeacon()` that got a response, marked when the response comes rather than when its body ends, with `getEntries()`, `getEntriesByType()`, and `getEntriesByName()` (#2166); the network's own times are zero, and there are no other entry types, no observers, and no buffer limit.
`Location` and `window.location` when the host has `URLParsing` (#1634), reading the document's URL, and `document.location`, the same object for the window's document and null for any other (#2414).
`document.referrer` is the host's `referrer`, which the page sets from its navigation's request; another document's is empty.
Its `href` setter (and so `window.location`'s), `assign()`, and `replace()` parse the URL against the document's base URL, throwing `SyntaxError` on failure, and then navigate an iframe's window as a new `src` would, through the host's `FrameLoading` (#2352); a top-level window cannot navigate, so there they throw `NotSupportedError`, as do `reload()` and the other setters everywhere.
`window.open()` when the host has `URLParsing` (#2111): it parses its URL against the document's, throwing `SyntaxError` on failure, and then opens a new auxiliary window (`AuxiliaryWindows`, #2438) and returns its `WindowProxy`, whatever the target and features (see Decisions).
The window is a realm over an about:blank document in the opener's origin, with `opener` set; the URL, unless empty, and its `location` navigate it through the host's `FrameLoading` with a `FrameNavigation` whose destination is "document" and whose client is the opener's document, keeping its `WindowProxy`.
`close()` closes only an auxiliary window, unloading and detaching it; `closed` is true for any detached window.
`HTMLIFrameElement` with `contentWindow` and `contentDocument` (#2217): an `iframe` connected to the document by a script's mutation gets a window (`ChildWindows`), a realm of its own in the engine's context group over a new `DocumentHost` holding an about:blank document in the creator's origin, with the creator's base URL as its about base URL and the creator host's services, and its `load` fires then; removing it detaches the window, whose `parent` and `top` become null.
An iframe with a `src` or `srcdoc` (#2219), when it is connected or either is set, navigates instead: the bindings resolve `src` and hand it to the host's `FrameLoading`, whose page asks for a new window (detaching the about:blank one), loads the document into it, and finishes, which fires the iframe's `load`; a host without one keeps the about:blank window.
Scripts see a frame's window through its iframe's `WindowProxy` (#2330), which forwards to whichever window is current, so `contentWindow`, `window[n]`, a message's `source`, and the frame's own `window` and `self` stay the same object across its navigations; `globalThis` is still the global (see Decisions).
The navigation's `sandboxesOrigin` is set when the iframe has a `sandbox` attribute without `allow-same-origin` (#2317); no other sandboxing flag is enforced, and the initial about:blank document keeps its creator's origin.
An iframe the parser inserts (#2221) gets its window before the next script runs, since the parser does not tell the bindings it inserted one: each script first looks for iframes in the document.
A `script` element's wrapper is an `HTMLScriptElement` (#2363), with its reflected attributes (`src`, `type`, `charset`, `integrity`, `crossOrigin`, `referrerPolicy`, `async`, `defer`, `noModule`) and `text`; `async` reflects only the attribute, without the "force async" flag.
When a `script` element that has not already started becomes connected through a script's mutation, the bindings hand it to the host's `ScriptElementLoading` with its `src` resolved, and the page runs its script in the realm and fires its `load` or `error` through the preparation.
The bindings keep "already started": the scripts in the document when a script first meets a `script` element, and before each script runs, are the parser's; `innerHTML`'s and `DOMParser`'s are marked as they are parsed, and every clone of a `script` element is taken as started.
An `img` element's wrapper is an `HTMLImageElement` (#2423): setting or removing its `src`, `srcset`, `sizes`, `crossorigin`, or `referrerpolicy`, or a `srcset`, `sizes`, `media`, or `type` of a `source` before it in a `picture`, runs "update the image data" in a microtask, standing in for a stable state, so only the last of a script's changes fetches.
It fetches through the host's Fetch with destination "image", no-cors or cors as `crossorigin` says, and decodes the answer through the host's `ImageDecoding` (#2435): `load` when it decodes, with `naturalWidth` and `naturalHeight` from the image, and `error` for a network error or bytes that do not decode; a host without a decoder loads any answer but a network error, with no size.
With no layout, `width` and `height` are the dimension attributes, or else the natural size; `complete` is true with no source or once the update has its answer.
The source is the first candidate URL of the first `picture` `source` with one, then of its own `srcset`, then its `src`; descriptors, `media`, and `type` are ignored, and the parser's images and insertions into a `picture` start no update.
An `input` whose `type` is `image` loads its `src` the same way when either is set (#2434), in no-cors mode; `new Image()` makes an `img`.
A `video` or `audio` element's wrapper is an `HTMLVideoElement` or `HTMLAudioElement`, under `HTMLMediaElement` (#2479), with `src` and `crossOrigin`: setting its `src` runs the media element load algorithm in a microtask, fetching through the host's Fetch with destination "video" or "audio", no-cors or cors as `crossorigin` says, and then fires `error`, since nothing plays media yet (#436); `source` children, `preload`, and the other members are not there.
A `link` element's wrapper is an `HTMLLinkElement` (#2493), with `href`, `rel`, `crossOrigin`, `integrity`, `referrerPolicy`, `type`, and `disabled`: when one whose `rel` has the `stylesheet` keyword, with an `href` and no `disabled`, is connected by a script's mutation, or has one of those attributes changed while connected, it fetches its stylesheet through the host's Fetch with destination "style", no-cors or cors as `crossorigin` says, with its integrity and referrer policy, and fires `load` for an ok answer of type `text/css` (an opaque one counts) and `error` otherwise.
The sheet is not applied to the page's style (#2504), and the links the parser inserts fetch nothing.
Before a removed iframe's window is detached, its document and its own iframes' documents unload (#2255), innermost first: a `pagehide` `PageTransitionEvent` and then `unload` fire at each window, targeting the window rather than its document; a navigation unloads the document it replaces the same way, as it asks for its new window (#2258).
The window's `length` counts them, and `window[0]` and up name them in the tree order of their iframes (#2244): an accessor per index on the global object, added and removed as the count changes.
Every realm of an engine shares one agent object (`bindings.sharedWeakMap(name)`), where `Blob`, `File`, `FormData`, `URLSearchParams`, `Event`, `AbortSignal`, and `AbortController` keep their objects' state, so one realm's objects pass another realm's brand checks (#2218, #2282): a frame's `fetch()` can follow its parent's signal, and one realm can dispatch another's event; an `ArrayBuffer` of any realm is recognized by its `byteLength` getter (`bindings.isArrayBuffer`).
The other interfaces still keep their state per realm.
URLs resolve against the document's base URL (`documentBaseURL`), which for an about:blank document is its about base URL.
`AbortController` and `AbortSignal`, with `AbortSignal.timeout()` only when the host has timers.
`ReadableStream` with its default controller and reader, `tee()`, async iteration (each call waiting on the one before, as Web IDL's ongoing promise), and `ReadableStream.from()` (#2032).
A `"bytes"` stream has a `ReadableByteStreamController`, with its `ReadableStreamBYOBRequest` and `autoAllocateChunkSize`, a `ReadableStreamBYOBReader`, and the byte stream tee (#1473), in `ReadableByteStream.js` over `ReadableStream.js`'s stream and reader records; a page's `fetch()` body is one.
They read views and buffers through the intrinsics the script captured when it ran, so a page that patches `ArrayBuffer` or the typed arrays does not change them.
`WritableStream` with its default controller and writer, and `pipeTo()` and `pipeThrough()` into one (#1473).
`ByteLengthQueuingStrategy` and `CountQueuingStrategy` (#1981), each realm's size functions shared by its strategies.
`TransformStream` with its default controller, built on the public `ReadableStream` and `WritableStream` constructors and the controllers they hand back (#1917).
`TextEncoder`, which only writes UTF-8, when the host has `TextEncodings`: UTF-8 encode and decode are theirs for every class, and without them a string body, a `Blob` part, `text()`, `json()`, or a `URLSearchParams` string throws a `TypeError` (#1560).
`TextDecoderStream` and `TextEncoderStream` (#1846), `TransformStream`s over a `TextDecoder` of their own and over UTF-8 encoding, the encoder holding a high surrogate that ends a chunk for the next.
`TextDecoder` when the host has `TextEncodings`: each one holds the page's decoder for its encoding, which keeps its own state between streaming calls.
`atob()` and `btoa()` when the host has `Base64Encoding` (#1551): the page's forgiving-base64 decodes and encodes, and `Base64.js` throws `InvalidCharacterError` for a failure or a code point above U+00FF.
`fetch()` when the host has `ResourceFetching` (#1466): the page's fetcher answers a filtered response through `fetchStreaming`, and `Response`'s `url` and `redirected` come from its URL list.
Every request a realm hands the fetcher carries its document's origin (#2283), so an iframe's requests go out from its own, and names its document as its client with the host's referrer policy (#2411), as does an iframe's navigation; an iframe's initial about:blank window takes its creator's referrer policy.
The response's body is a stream that reads the page's body a piece at a time as it pulls (#1483); aborting the request's signal cancels the fetch in flight, or errors the body with the signal's reason and cancels the rest of it.
An opaque response's body is hidden from the page but not cancelled, so its fetch goes on until it ends or the signal aborts it (#2178); a fetch whose response has any other null body is cancelled when it answers.
Keepalive requests in flight share the window's 64 KiB quota of body bytes, and one that would go over it rejects with `TypeError` (#2167); a request counts until its response's body ends, fails, or is cancelled, or until its response comes when that body is null or opaque.
`XMLHttpRequest`, `XMLHttpRequestUpload`, and `ProgressEvent` when the host has `ResourceFetching` (#1596): requests go through the page's fetcher as `fetch()`'s do, in mode "cors", and the body is answered whole; `responseXML` and a `"document"` response are HTML only, and a synchronous request is answered by the fetcher's `fetchSynchronously` before `send()` returns (see Decisions).
A request in flight when its window is detached ends without events when its answer or timeout comes, as HTML's "abort a document" ends it (#2318); `fetch()` and `EventSource` in a detached window go on.
`EventSource` (#2061) when `fetch()` exists: it reads the event stream through `fetch()` as the body arrives, reconnects after the stream's `retry` time (3 seconds by default) with `Last-Event-ID`, and fires `MessageEvent`s, whose `source` and `ports` are only what their init gives.
A network error fails the connection instead when the URL is not HTTP(S) or is of another origin (#2128; see Decisions).
`Navigator` and `navigator` (#2110), with NavigatorID's members that do not need the user agent string (`platform` is "MacIntel"; see Decisions), `onLine` (always true), and `sendBeacon()` when `fetch()` exists: it parses the URL against the document's, throws `TypeError` on failure or a scheme other than `http` or `https`, and sends a credentialed keepalive `POST` through `fetch()`, in mode "no-cors" unless the body's type is not CORS-safelisted; a body that would go over the keepalive quota returns false, a stream body throws `TypeError`, and the beacon's response body is read to its end so that it stops counting.
Its text response is decoded by the host's `TextEncodings.decode`, so a byte order mark overrides the charset there, not in the bindings.
The window's `cookieStore` and `CookieStore` when the host has `CookieStoreAccess` (#1212): the methods convert their arguments and the page answers, running the method steps and the algorithms (Cookies' `ScriptCookieStore`).
`structuredClone()` (#1607), in JavaScript in one pass: the JavaScript values HTML serializes, and `Blob`, `File`, and `DOMException`; any other platform object, a function, a symbol, or a `SharedArrayBuffer` throws a `DataCloneError`, and an `ArrayBuffer` in the `transfer` list is detached once the clone has its bytes (#1982); nothing else is transferable yet.
`window.postMessage()` (#2245): a structured clone of the message, made in the target window's realm, delivered as a trusted `message` event in a task (a timer due now) when the target origin is `*` or the window's; its `source` is the entry window, which the host sets whenever it calls into a realm (`DOMBindings.asEntry`) and which stands for HTML's incumbent one, since JavaScriptCore does not say which realm called a function; a window's origin is that of its document's base URL. No `MessagePort`s.
An `HTMLElement`'s `style` when the host has `StyleDeclarationParsing` (#2070): a writable `CSSStyleDeclaration` whose declarations live only in the `style` attribute, read through the page's parser on each access and written back as its serialization after each change; named properties, indices, and `in` come from a proxy, as they do for `getComputedStyle()`.
The `CSS` namespace with `supports()`, both forms, when the host has `StyleDeclarationParsing` (#1671); `CSS.escape()` is not here yet.
Event handler IDL attributes (#2248): GlobalEventHandlers on `HTMLElement`, `Document`, and the window, and WindowEventHandlers on the window, each adding one listener once set (`EventHandlers.js`); the window's `onerror` only keeps its handler, which `reportException` calls with the error's arguments.
`[SecureContext]` is the page's to keep, by giving no `CookieStoreAccess` to a non-secure context; `onchange` is kept, but no change event is fired yet.

Not here yet: the element interfaces (#1385), live collections (#1384), the DOM members the first bindings leave out (#1388), freeing unreachable nodes (#1386), the events the engine fires (`load`, input, focus: #421), event handler content attributes (`onclick="..."`), `requestAnimationFrame()`, and the app's event loop behind `TimerScheduling` (#422).
Not here ever: choosing which scripts run, or fetching them; that is the page glue's, which the bindings only tell when a `script` element a script inserted becomes connected.

## Contract

Exposed: `JavaScriptCoreEngine`, a `@MainActor` `PageScriptEngine`.
Everything else is internal.
A realm made with a `DocumentHost` reads and changes the page through it; one made without has a null `document` and no DOM interfaces.

Consumed: `ScriptEngineInterface`; `DOMTree`, `NodeID`, `DOMError`, and `NodeOrString` from `DOM`; `DocumentTree`'s fragment parsing and serialization from `DocumentParser`; and the system's `JavaScriptCore` framework.

## Conformance

None of its own: JavaScriptCore is Apple's, and the DOM's conformance is measured by web-platform-tests pages through the testharness adapter (#1343).
Tests in `Tests/JavaScriptCoreEngineTests` run fixture scripts from `Tests/Fixtures/Scripts`, some against the page `Tests/Fixtures/Pages/bindings.html`, and check what they print and throw.
Their selectors and computed style are fakes (`FakeSelectors.swift`), since the real ones are the page's.
Their form encodings, base64, image decoder, MIME type parser, text encodings, URL parser, and URL patterns are the real ones, FormEncoding, Infra, Images, MIMESniffing, TextEncoding, WebURL, and URLPattern (test-only dependencies), behind the seams (`PageForms.swift`, `PageBase64.swift`, `PageImages.swift`, `PageMIMETypes.swift`, `PageEncodings.swift`, `PageURLs.swift`, `PageURLPatterns.swift`).

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
