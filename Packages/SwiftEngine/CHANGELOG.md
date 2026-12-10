# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- The Swift engine draws the next bands ahead of the scroll, so a fast scroll shows no blank bands.
- Text selection on iOS and iPadOS: long press for a word, handles, Copy and Select All.
- Swift engine download links and retries are written as they arrive, with progress and Cancel.
- Swift engine pages save attachments and download links instead of showing them.
- Page zoom works in Swift engine pages.
- Find in page works in Swift engine pages, highlighting the current match.
- Swift engine pages save a response they cannot show as a download.
- SwiftEngine(cookieStore:hstsStore:httpCache:) fetches with an HTTP cache the engine keeps for its lifetime.
- SwiftEngine(cookieStore:hstsStore:) fetches with an HSTS store as well as a cookie store.
- Added images: img elements are fetched through Fetch, decoded, and drawn.
- Pages run their classic scripts on JavaScriptCore: inline and external scripts at their `</script>` while the page is parsed again, `defer` and `async` scripts after, with console output and uncaught exceptions in the unified log (category `Console`).
- Swift engine pages report their site icon, fetched through the page's own transport.
- A Swift engine page that loads before its view is sized, as a restored tab does, renders once at the view's size instead of twice.
- The Swift engine loads `<link rel=stylesheet>` and @import stylesheets through Fetch, with the page as the referrer, before it shows the page.
- Font-relative units (ex, ch, cap, ic) and line-height: normal use real font metrics in the Swift engine.
- Text in the Swift engine can be selected: click and drag, double-click for a word, triple-click for a paragraph, Shift-click to extend, Select All, and Copy as plain text.
- Added SwiftEngine(cookieStore:), so pages send and store cookies through the given store.
- Drew bands off the main actor into pictures kept per rendering, band, and scale (the 24 most recently used), so scrolling over drawn bands only shows them again; added a release-build benchmark of drawing every band of a long page.

- Kept the scroll view across documents and made it fill its space: a new document no longer opened at the last document's scroll offset, and the viewport no longer took the width of the last rendering.
- Fetched `http` and `https` through `FetchTransport` (Fetch over Network.framework), so plain `http` pages load, and sorted Fetch's network errors into the navigation failure reasons.

- Added keyboard scrolling: the arrows, page up and down, space and shift-space, home and end, and command-up and command-down, while the page has the focus.
- Restored the scroll position on back, forward, and reload, and navigated to fragments of the shown document by scrolling to their target without fetching; a new document with a fragment scrolls to it once laid out.
- Logged how long fetching, parsing, and rendering take, and ignored empty viewports.
- Added `SwiftEngine` and its page: loading through DocumentLoader, Style, Layout, Paint, and Raster off the main actor, a banded scrolling content view, re-layout on resize, link clicks with a pointing hand, session history, and failures sorted into the contract's reasons.
- Generated the SwiftEngine package.
