# SwiftEngine

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The repo's own engine behind `EngineInterface` (plan component A5, milestones E-5 and E-6): a page that loads a URL with `DocumentLoader`, fetches its linked and imported stylesheets through Fetch, styles it with `Style` (with real font metrics), lays it out with `Layout` and Typesetting's real `TextMeasurer`, paints it with `Paint`, and shows the display list with Raster's `DisplayListView`; follows clicked links; keeps a session history for back and forward.

Not here: any stage's own logic (each stage is its package's), the DOM scripts see (JavaScriptCoreEngine's bindings), subresources other than stylesheets (images, fonts), forms, find, zoom, and the browser's UI.

## Contract

Exposed: `SwiftEngine`, an `Engine` named "Swift" with the identifier `io.github.oncemoreintotheabyss.SwiftEngine`, which saved sessions store and so must never change.
`SwiftEngine(transport:)` takes the `HTTPTransport` that fetches `http` and `https` (`FetchTransport` by default; tests pass a fake).
`SwiftEngine(cookieStore:)` fetches through `FetchTransport` with a `Fetcher` holding that `Cookies.CookieStore`, so pages send and store cookies, in their requests and, when it is a `SynchronousCookieStore`, in `document.cookie`; the default has none.
`SwiftEngine(cookieStore:hstsStore:)` adds a `WebSecurity.HSTSStore` to that `Fetcher`, so Known HSTS Hosts load over `https`, and `SwiftEngine(cookieStore:hstsStore:httpCache:)` a `Fetch.HTTPCachePartition` (the app gives `HTTPCache`'s `PrivateCache`), which lasts as long as the engine.
`SwiftEngine(cookieStore:hstsStore:httpCache:proxyCredentials:)` also gives Fetch's `NetworkFrameworkHTTP` a `Fetch.ProxyCredentialProvider`, asked when a proxy answers 407 (issue 711).
Its pages are `any Page`; the concrete type is internal.

Consumed: `Engine`, `Page`, `NavigationFailure` from EngineInterface; `DocumentLoader`, `HTTPTransport`, `TransportResponse`, `LoadedDocument`, `LoadingError`, `FetchTransport` from DocumentLoader; `NetworkError` from Fetch; `DOMTree` reads from DOM; `StyleResolver`, `StyledDocument`, `MediaEnvironment`, `Stylesheet`, `DocumentStylesheets`, `StylesheetLoading` from Style; `Fetcher`, `Request`, `Response` from Fetch; `CSSStylesheetDecoding` from CSSParser; `Encoding` from TextEncoding, to decode stylesheets and scripts; `DocumentLayout`, `FragmentTree`, `Fragment` from Layout; `DocumentPainter` from Paint; `ImageDecoder` and `DecodedImage` from Images; `ReplacedContent` from StyleOutput; `DisplayListView`, `CoreGraphicsRasterizer`, and `RasterResources` from Raster; `TextMeasurer` from Typesetting; `WebURL`; `PageScriptEngine`, `ScriptRealm`, `ScriptSource`, `ScriptError`, `ConsoleMessage` from ScriptEngineInterface; `JavaScriptCoreEngine`; `ExternalScripts` and `PageScriptRunner` from PageScripts; `MIMEType` from MIMESniffing; ASCII case-insensitive match from Infra.

## How a page works

- `SwiftPage` (`@MainActor`, `@Observable`) holds the state the contract asks for, the current `LoadedDocument`, its `RenderedPage`, and a `SessionHistory`.
- A navigation (`navigate(to:kind:)`): `DocumentFetcher` fetches and parses off the main actor; `PageScripting` runs the page's scripts (below); `PagePreparation` reads the title, loads the author stylesheets into a `PreparedDocument` (`PageStylesheetLoader`, below), and renders, off the main actor; the result is committed to the history (push, reload, or traverse to an index) only if no newer navigation or stop came in between.
  A failure leaves the previous page and history alone.
- `RenderedPage` is one rendering for one `Viewport` (size and display scale): the styled document, the fragment tree, the display list, the content size, and `link(at:)` (`HitTester`, then `StyledDocument.node(for:)`, then `LinkResolver`).
- `PageContentView` is a vertical `ScrollView` whose size is the viewport.
  It holds `PageCanvas`, which shows the display list in 1024-pixel bands (`PageBands`), one `BandView` each, in a `LazyVStack`.
  A `BandView` shows its picture from the page's `BandImageCache`, keyed by `BandKey` (rendering, band, scale), and asks the cache to draw it off the main actor when it appears; the cache keeps the 24 most recently used pictures of the shown rendering.
  Taps go to `activateLink(at:)` and give the page the keyboard focus, hovering to `hover(at:)`, which sets the pointer.
  It reports its scroll offset (`scrollPositionDidChange(to:)`) and follows the page's `scrollRequest` through a `ScrollPosition`; scrolling keys go to `scroll(_:)` with a `KeyboardScroll`.
  A new content view of the same page (its tab selected again) starts at `contentViewScrollOffset`, where the last one was scrolled.
- Each `SessionHistoryEntry` holds a URL, the number of the document that shows it, and the scroll position saved when it was left.
  A commit saves the current position, then scrolls the new document (`SwiftPage+Scrolling`): to the entry's saved position on reload and traversal, else to the URL's fragment (`RenderedPage.scrollPosition(forFragment:)`, through `IndicatedPartFinder` and `HitTester.top(ofAny:)`), else to the top.
  A push to the same URL but for a fragment, and a traversal to an entry of the shown document, only scroll.
- Stylesheets: `PageStylesheetLoader` is Style's `StylesheetLoading`.
  It resolves a `link`'s URL against the document's base URL and an `@import`'s against its stylesheet's, fetches it with `Request.stylesheet(at:for:)` through a `SubresourceFetching` (the engine's Fetch `Fetcher`, or `TransportSubresourceFetcher` over another transport), keeps only an OK `text/css` response (any type from the document's own origin in quirks mode), and decodes it with `CSSStylesheetDecoding`, the document's encoding as the fallback.
  Style and Layout measure with the same `TextMeasuring` (`TextMeasurer()` in the app).
- Images: `PageImageLoader` finds each HTML `img` with a `src`, resolves it against the document's base URL, fetches each distinct URL once with `Request.image(at:for:)` through the same `SubresourceFetching`, at the same time as the stylesheets, decodes it with `Images`, and numbers each distinct URL from 1 by its place in tree order, so an image keeps its number however the fetches finish (`PageImages`, kept in the `PreparedDocument`).
  `RenderedPage` marks the styled document's `img` elements replaced with them (`StyledDocument.markImages`), and keeps the decoded images, which `PageCanvas` hands to each band's raster through `BandImageCache.draw(_:displayList:size:decodedImages:)`.
  An image that fails is an empty box sized by its attributes.
  An `object` with a `data` is loaded the same way, with `Request.object(at:for:)`, and marked replaced (`StyledDocument.markObjects`) only once its resource has decoded as an image; until then, or when it is anything else, it shows its fallback content.
- A new viewport renders again with the kept document, at most one render at a time, the latest viewport winning (`SwiftPage+Viewport`), so resizes during a render are coalesced into one.
  Until it lands the old rendering stays shown from the top left, clipped or with space beside it.
  A page has no viewport until its content view reports one: a navigation that commits before then (a restored tab) sets the title, address, and history without rendering, and renders, then scrolls (`PageRenderingState.deferredScrollRestores`), when the size arrives.
- Text selection (`SwiftPage+Selection`): the selection is a DOM `Selection`.
  `RenderedPage.text` is a `PageText`: the DOM, the styled document, and a `TextLayoutIndex` of every line with selectable text (generated content left out) at absolute positions.
  `TextHitTester` finds the text position (`TextPosition`: styled text node and offset, which is the DOM offset too) nearest a point: the nearest line, vertically then horizontally, then the nearest text on it, then Layout's nearest caret position.
  `SelectionPointer` turns presses and drags into `pressSelection(at:clickCount:extending:)` and `dragSelection(to:)`, counting clicks with `ClickCounter`, and follows a link on a single click that did not drag; a double-click selects a word (Typesetting's `WordBoundaries` in the text node), a triple-click the text of the block container (`TextUnits`), and a drag after either grows by that unit (`SelectionAnchor`).
  Shift extends from the anchor.
  `SelectionCommands` answers the Edit menu's Copy (`selectedText`, built from the laid-out lines by `SelectedText`) and Select All on macOS, and resolves the accent color for the highlight.
  Each change paints the shown rendering again off the main actor with a `TextSelectionHighlight` (`RenderedPage.painted(highlighting:)`), one paint at a time, latest wins, and shows it as a new rendering, so the visible bands draw again.
- Scripts (`PageScripting`): when the parsed document has a `script` or `noscript` element, `ScriptFetcher` fetches its external classic scripts (`ExternalScripts`) all at once off the main actor, `JavaScriptCoreEngine` makes a window realm, and the page's text (the body decoded with the encoding loading settled on, `FetchedDocument.text`) is parsed again on the main actor with a `PageScriptRunner`, scripting enabled.
  The scripts read and change the document as far as it is parsed, through the realm's `DocumentHost` (`PageScripting+Document`): `PageSelectors`, `PageComputedStyle` for the page's viewport, and `PageStyleDeclarations`, from Style's `PageStyle`, and the rules of its URLs, headers, forms, MIME types, text encodings, and cookies, each from the package that owns them.
  Their `fetch()` and `XMLHttpRequest` go through a `PageFetcher` over the engine's `Fetcher`, with the document's `RequestClient`; `PageTasks` runs each answer as one of the page's tasks, once it is shown, and `LiveDocument.stop()` cancels the rest.
  Their `WebSocket`s are PageFetching's `PageWebSockets` over the same `Fetcher` and `RequestClient`, so the document's policies, origin, and cookies apply; `LiveDocument.stop()` closes them with 1001.
  The document's linked and imported stylesheets start loading before them (`PagePreparation.start`) and are waited for until the deadline, so `getComputedStyle()` in a script sees those before it in the document.
  What they leave is what is styled and shown.
  An event handler content attribute is checked against the document's Content Security Policy as it is set (`EventHandlerPolicy`).
  The page keeps the realm and the host, which holds the tree from then on, as its `LiveDocument` while the document is shown.
  Whatever runs a script after that (a timer, an event, an answer) does it in `LiveDocument.run(_:)`, whose end shows what the script changed (`SwiftPage+Changes`).
  Its timers do (`PageTimers`, on EventLoop's `MainActorHost`), from when the document is shown until the page is closed or shows another, and so does its `load`, which fires once its stylesheets and images have landed or failed (`finishLoadingShownDocument()`), and never in a page that was stopped.
  Console output and uncaught exceptions go to the unified log, category `Console` (`ConsoleLog`).
- Timings go to the unified log, subsystem `io.github.oncemoreintotheabyss.SwiftEngine`, category `Timing`: fetch and parse, parse, parse with scripts, and style plus layout plus paint per render.

## Conformance

No upstream suite.
Tests drive the page through fixture pages in `Tests/Fixtures/pages/`, served at `https://example.test/` by `FixtureTransport` (never the network), measured with Typesetting's `FixedWidthTextMeasurer` so click points are exact; hit testing runs against Layout's fixture fragment trees; the engine is also used only through `any Engine` and `any Page`.

## Seen in the running app

Checked on macOS 27.2 with a debug build (times are debug; release is about three to five times faster):

- `welcome.html` (this package's fixture, served from a local HTTP server): headings, a bordered paragraph, emphasis, monospace, page colors all drawn; the `script` did not run.
  Fetch and parse 5 ms, style, layout, and paint 23 to 44 ms at 900 wide; again at 520 wide on resize, 25 ms, lines rewrapped.
- `https://example.com/`: rendered, except its `light-dark()` background (Style does not read it).
- Links: from `welcome.html` to `first.html` and to `https://example.com/`; back, forward, and back again with the buttons' enabled states right; the pointing hand over followable links and the arrow over `mailto:`, which did nothing when clicked.
- `https://danluu.com/` (23 KB): parse 33 ms, style, layout, and paint 404 ms; scrolled to 60%, bands below the first drew; a link clicked there followed a redirect to Patreon (parse 1.45 s, render 0.3 s), whose final URL the address bar showed; back returned to the list (at the top, before scroll restoration).
- `long.html` (this package's 137 KB fixture, from a local server): a section link scrolled to its heading without fetching, the address showing `#section-3`; space and the down arrow scrolled about 340 pixels in a 342-pixel viewport; back and forward between the two entries only scrolled, each to where it had been left; loading `first.html` and going back fetched `long.html#section-3` again and restored the exact position; after a click on the page, End went to the bottom.
- `http://info.cern.ch/`: refused by App Transport Security under `URLSessionTransport`.
  Through `FetchTransport` it loads: fetch and parse 360 to 724 ms, render 14 ms; its first link loaded `TheProject.html` (fetch and parse 366 ms).
- Through `FetchTransport` (Network.framework, never run against a real server before): `https://example.com/` fetch and parse 172 ms, render 14 ms; `https://danluu.com/` fetch and parse 206 to 757 ms (parse 34 to 40 ms), render 390 to 430 ms; its links to `danluu.com/astra-testing/` (fetch and parse 328 ms) and to Patreon posts (235 to 249 ms, following their redirects) loaded.
  No fetch failed.
- A scroll position restored onto a new document was first seen wrong: a fresh `danluu.com` opened scrolled down.
  Recreating the scroll view per document (`.id` on it) let the old one write its offset back into the `ScrollPosition` after the new document's request; the identity now sits on the canvas inside, and the canvas takes the content's full height so the scroll view never measures the lazy stack's estimate.
  Seen after the fix: a new document at the top, back restoring the bottom of `danluu.com`, and a link clicked there followed.
- Bands drawn off the main actor (`danluu.com`, debug build): each band's picture took 11 to 27 ms on a background thread, and the page showed it; scrolling to the middle and the end through the scroll bar drew four new bands, and scrolling back to the middle drew none.

## Next

What this engine most needs, roughly in order:

1. Fetching: Fetch's HTTP is HTTP/1.1 with one request per connection and no content codings, and bodies arrive all at once, so nothing is shown until the whole page is in.
   The HTTP cache and HTTP/2 are Fetch's next steps; cookies are on in the app.
2. Scrolling: horizontal overflow (the scroll view is vertical only), smooth keyboard scrolling, `:target`, and scrolling a fragment's target into view inside nested scroll containers.
   Proper scrolling also wants Paint's display list split by scroll container and a compositor, so a scroll does not draw again.
3. Faster rendering: style, layout, and paint all run again on every width change; see the resizing decision for where the time goes and the issues that follow it.
4. Drawing: a band not yet drawn shows blank for the 3 ms (release) its picture takes, so a fast fling can show blank bands for a frame; drawing the next band ahead of the scroll, and smaller tiles than a full band, would hide it. 1.8 ms of each band is the surface and two copies of its pixels (`Bitmap`, then `makeImage`); a Raster entry point that gives a `CGImage` straight from the context would save the copies.
   Proper scrolling and animation want Paint's list split into layers and a compositor.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
