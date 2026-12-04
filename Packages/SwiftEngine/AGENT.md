# SwiftEngine

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The repo's own engine behind `EngineInterface` (plan component A5, milestones E-5 and E-6): a page that loads a URL with `DocumentLoader`, styles it with `Style`, lays it out with `Layout` and Typesetting's real `TextMeasurer`, paints it with `Paint`, and shows the display list with Raster's `DisplayListView`; follows clicked links; keeps a session history for back and forward.

Not here: any stage's own logic (each stage is its package's), scripts (none run), subresources (style sheets, images, fonts), forms, selection, find, zoom, and the browser's UI.

## Contract

Exposed: `SwiftEngine`, an `Engine` named "Swift" with the identifier `io.github.oncemoreintotheabyss.SwiftEngine`, which saved sessions store and so must never change. `SwiftEngine(transport:)` takes the `HTTPTransport` that fetches `http` and `https` (`FetchTransport` by default; tests pass a fake). Its pages are `any Page`; the concrete type is internal.

Consumed: `Engine`, `Page`, `NavigationFailure` from EngineInterface; `DocumentLoader`, `HTTPTransport`, `TransportResponse`, `LoadedDocument`, `LoadingError`, `FetchTransport` from DocumentLoader; `NetworkError` from Fetch; `DOMTree` reads from DOM; `StyleResolver`, `StyledDocument`, `MediaEnvironment` from Style; `DocumentLayout`, `FragmentTree`, `Fragment` from Layout; `DocumentPainter` from Paint; `DisplayListView` from Raster; `TextMeasurer` from Typesetting; `WebURL`.

## How a page works

- `SwiftPage` (`@MainActor`, `@Observable`) holds the state the contract asks for, the current `LoadedDocument`, its `RenderedPage`, and a `SessionHistory`.
- A navigation (`navigate(to:kind:)`): `DocumentFetcher` fetches and parses off the main actor; `PagePreparation` reads the title and renders off the main actor; the result is committed to the history (push, reload, or traverse to an index) only if no newer navigation or stop came in between. A failure leaves the previous page and history alone.
- `RenderedPage` is one rendering for one `Viewport` (size and display scale): the styled document, the fragment tree, the display list, the content size, and `link(at:)` (`HitTester`, then `StyledDocument.node(for:)`, then `LinkResolver`).
- `PageContentView` is a vertical `ScrollView` whose size is the viewport. It holds `PageCanvas`, which draws the display list in 1024-pixel bands (`PageBands`), one `DisplayListView` each, in a `LazyVStack`. Taps go to `activateLink(at:)` and give the page the keyboard focus, hovering to `hover(at:)`, which sets the pointer. It reports its scroll offset (`scrollPositionDidChange(to:)`) and follows the page's `scrollRequest` through a `ScrollPosition`; scrolling keys go to `scroll(_:)` with a `KeyboardScroll`.
- Each `SessionHistoryEntry` holds a URL, the number of the document that shows it, and the scroll position saved when it was left. A commit saves the current position, then scrolls the new document (`SwiftPage+Scrolling`): to the entry's saved position on reload and traversal, else to the URL's fragment (`RenderedPage.scrollPosition(forFragment:)`, through `IndicatedPartFinder` and `HitTester.top(ofAny:)`), else to the top. A push to the same URL but for a fragment, and a traversal to an entry of the shown document, only scroll.
- A new viewport renders again with the kept document, at most one render at a time, the latest viewport winning (`SwiftPage+Viewport`).
- Timings go to the unified log, subsystem `io.github.oncemoreintotheabyss.SwiftEngine`, category `Timing`: fetch and parse, parse, and style plus layout plus paint per render.

## Conformance

No upstream suite. Tests drive the page through fixture pages in `Tests/Fixtures/pages/`, served at `https://example.test/` by `FixtureTransport` (never the network), measured with Typesetting's `FixedWidthTextMeasurer` so click points are exact; hit testing runs against Layout's fixture fragment trees; the engine is also used only through `any Engine` and `any Page`.

## Seen in the running app

Checked on macOS 27.2 with a debug build (times are debug; release is about three to five times faster):

- `welcome.html` (this package's fixture, served from a local HTTP server): headings, a bordered paragraph, emphasis, monospace, page colors all drawn; the `script` did not run. Fetch and parse 5 ms, style, layout, and paint 23 to 44 ms at 900 wide; again at 520 wide on resize, 25 ms, lines rewrapped.
- `https://example.com/`: rendered, except its `light-dark()` background (Style does not read it).
- Links: from `welcome.html` to `first.html` and to `https://example.com/`; back, forward, and back again with the buttons' enabled states right; the pointing hand over followable links and the arrow over `mailto:`, which did nothing when clicked.
- `https://danluu.com/` (23 KB): parse 33 ms, style, layout, and paint 404 ms; scrolled to 60%, bands below the first drew; a link clicked there followed a redirect to Patreon (parse 1.45 s, render 0.3 s), whose final URL the address bar showed; back returned to the list (at the top, before scroll restoration).
- `long.html` (this package's 137 KB fixture, from a local server): a section link scrolled to its heading without fetching, the address showing `#section-3`; space and the down arrow scrolled about 340 pixels in a 342-pixel viewport; back and forward between the two entries only scrolled, each to where it had been left; loading `first.html` and going back fetched `long.html#section-3` again and restored the exact position; after a click on the page, End went to the bottom.
- `http://info.cern.ch/`: refused by App Transport Security under `URLSessionTransport`. Through `FetchTransport` it loads: fetch and parse 360 to 724 ms, render 14 ms; its first link loaded `TheProject.html` (fetch and parse 366 ms).
- Through `FetchTransport` (Network.framework, never run against a real server before): `https://example.com/` fetch and parse 172 ms, render 14 ms; `https://danluu.com/` fetch and parse 206 to 757 ms (parse 34 to 40 ms), render 390 to 430 ms; its links to `danluu.com/astra-testing/` (fetch and parse 328 ms) and to Patreon posts (235 to 249 ms, following their redirects) loaded. No fetch failed.
- A scroll position restored onto a new document was first seen wrong: a fresh `danluu.com` opened scrolled down. Recreating the scroll view per document (`.id` on it) let the old one write its offset back into the `ScrollPosition` after the new document's request; the identity now sits on the canvas inside, and the canvas takes the content's full height so the scroll view never measures the lazy stack's estimate. Seen after the fix: a new document at the top, back restoring the bottom of `danluu.com`, and a link clicked there followed.

## Next

What this engine most needs, roughly in order:

1. Fetching: Fetch's HTTP is HTTP/1.1 with one request per connection and no content codings, and bodies arrive all at once, so nothing is shown until the whole page is in. Cookies, the HTTP cache, and HTTP/2 are Fetch's next steps.
2. Scrolling: horizontal overflow (the scroll view is vertical only), smooth keyboard scrolling, `:target`, and scrolling a fragment's target into view inside nested scroll containers. Proper scrolling also wants Paint's display list split by scroll container and a compositor, so a scroll does not draw again.
3. Faster rendering: style, layout, and paint all run again on every width change. Restyle only when a media query's result changes, and lay out incrementally.
4. Drawing off the main actor: each band is drawn in `DisplayListView`'s `body` on the main actor (5 to 15 ms per band of 900 by 1024 at 2x). Fine for now; a view that rasterizes bands in a task and caches them comes next.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- The scroll view lives as long as the page; a new document replaces only the canvas inside it (`.id` on the canvas), and the scroll view fills the space it is given (`maxWidth` and `maxHeight` infinite) rather than hugging the canvas, which made the viewport the width of the last rendering.
- `http` and `https` go through `FetchTransport` (Fetch over Network.framework) by default, so App Transport Security no longer refuses plain `http`. Fetch's `NetworkError.Kind` is sorted into the contract's reasons: `cannotConnect` and `connectionLost` are `cannotConnectToHost`, `notConnectedToInternet` is `noNetwork`, `secureConnectionFailed` is `tlsFailure`, `cannotFindHost`, `timedOut`, and `cancelled` are themselves, and `blocked`, `badServerResponse`, `fileNotFound`, and `other` are `other`; the description is the error's message. `URLError`s are still sorted, for a caller that passes another transport.

- Keyboard scrolling: an arrow moves 40 CSS pixels and a page seven eighths of the viewport, as in Chromium; space and shift-space page, home and end and command-up and command-down go to the ends, as on macOS. Option-arrows are left alone. The scroll is immediate, not animated. The keys work only while the page has the focus, which a click on it gives (`focusable()` with the focus ring hidden), so typing in the address bar is never taken. The keys are handled by the page rather than left to the scroll view so that they share the page's scroll position, its limits, and its tests.
- The page asks the view to scroll with a numbered `ScrollRequest`, which the view applies to a `ScrollPosition`; the view reports its offset (content offset plus the top inset) back with `onScrollGeometryChange`. Rejected: binding a `ScrollPosition` held by the page, which the scroll view writes on every user scroll and which then invalidates every observer of the page. The offset is not observed, so scrolling does not redraw anything.
- Requested positions are limited to between 0 and the content height less the viewport height before they are sent, so a restored position on a page that became shorter, or a target near the end, lands where the page really scrolls to, and tests can check the number.
- Scroll restoration follows `scrollRestoration`'s default, `auto`, always (there are no scripts to set it to `manual`). The position is saved when a navigation commits, not when it starts, so scrolling while a page loads counts. Reload restores too, as browsers do. Restoring wins over the fragment on traversal; a traversal to an entry whose position was never saved scrolls to its fragment.
- Fragment navigation is the standard's: the same URL apart from the fragment, and a fragment present (so `page.html` from `page.html#x` fetches, and `page.html#` scrolls to the top without fetching), whether typed or clicked. It pushes an entry for the same document and does not cancel a navigation under way, as in the standard. A traversal to an entry of the same document cancels one, as other traversals do. No `hashchange` event (no scripts) and no `:target` (Style has no hook for it).
- Entries remember their document by a number. When a traversal or reload brings a new document for an entry, every entry that shared the old one gets the new one, as the standard's entries share a document state, so back from a refetched fragment entry to its sibling only scrolls.
- The indicated part: the first element whose `id` is the fragment, else the first HTML `a` whose `name` is, tried with the fragment as is and then percent-decoded (UTF-8, invalid bytes replaced); an empty fragment or an ASCII case-insensitive `top` is the top of the document; anything else scrolls nowhere. The target's top is the highest fragment of the element or anything inside it, so an inline `a name` with text works; an element with no box scrolls nowhere. Rejected: Foundation's `removingPercentEncoding`, which gives up on a stray `%` where the URL standard keeps it.
- Empty viewports are ignored. A scroll view first reports a size of zero, and a page laid out at zero wide was seen in the running app (one word per line, 32 ms wasted).
- Stage timings go to the unified log (`os.Logger`, `notice` level) so they can be read from the running app without a debugger. Rejected: `print` (lost in a GUI app) and signposts (need Instruments to read).
- The display list is drawn in bands of 1024 CSS pixels, each a `DisplayListView` of the list moved up by a transform, in a `LazyVStack`. Measured: a band of `welcome.html` at 900 by 1024 and 2x draws in 15 ms in a debug build, 5 ms in release. One `DisplayListView` of the whole page was rejected: Raster refuses surfaces over 16,384 device pixels, which a page passes at 8,192 CSS pixels at 2x, and it draws the whole page whenever its body runs. `PageCanvas` is `Equatable` on a counter of renderings, so moving the pointer (which changes the hovered link) does not draw the page again.
- The canvas covers the whole content: the fragment tree handed to Paint has the content's size as its viewport, since Paint fills the larger of the viewport and the root's border box, and a scrolling page is taller than its viewport. Paint should learn about the scrollable area itself.
- The content's height is the lowest edge of any fragment or of the root's margin box, at least the viewport's height. A real scrollable overflow rectangle is Layout's to give.
- Hit testing walks the fragment tree from the root, later children first (they are painted later), searching children even outside their parents, and gives the deepest fragment with a styled node; a line box or anonymous box gives its nearest ancestor with one. Paint draws floats and positioned boxes in another order, so a point over overlapping floats or positioned boxes may find the wrong one.
- Links are the nearest `a` or `area` with an `href` that is the hit node or an ancestor, resolved with `WebURL` against the document's base URL (the first `base` with an `href`, as the HTML standard says). `http` and `https` are followed from any page; `file` only from a `file` page, as browsers keep network pages away from local files; every other scheme (`mailto:`, `javascript:`, `data:`) is ignored and gets no pointing hand.
- The pointer is SwiftUI's `pointerStyle(.link)` while over a followable link, from `onContinuousHover`. It is macOS-only in SwiftUI, so on iPadOS the pointer does not change.
- Session history is this package's `SessionHistory`: URLs only, an entry pushed when a navigation commits (not when it starts), the forward entries dropped on push, back and forward loading the neighbor's URL again and recording where it ended up after redirects. A failed or stopped navigation changes nothing. Rejected: keeping each entry's document for an instant back (memory; and pages are refetched by every browser without a cache, as `URLSessionTransport` is).
- A navigation is numbered; a result that arrives after a newer navigation or a stop is dropped. Stopping reports `cancelled` with the stopped URL, as the contract asks.
- Failures: `http` and `https` are fetched through the transport directly so a `URLError`'s code can be sorted into the contract's reasons (host not found, cannot connect, no network, timed out, TLS, cancelled); the loader's own errors (unreadable file, not HTML, unsupported scheme) are `other` with the loader's message. `DocumentLoader.load` would have reduced the transport's error to a string. DocumentLoader's `transportFailed` should carry the error's kind (#223).
- Style runs again with every new viewport, not only layout: media queries and viewport units depend on the size. The document is kept so parsing is not repeated.
- The title is the first HTML `title` element's child text, stripped and collapsed, read off the main actor once per document.
- The pipeline is called directly rather than through RenderPage's `PagePipeline`: the page needs the styled document and fragment tree, not a PNG, and depending on a command-line tool's package for that would be backwards.
- Named `SwiftEngine` with the display name "Swift": the engine is this repo's Swift code, beside "WebKit". The identifier follows WebKitEngine's pattern.
