# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Drew bands off the main actor into pictures kept per rendering, band, and scale (the 24 most recently used), so scrolling over drawn bands only shows them again; added a release-build benchmark of drawing every band of a long page.

- Kept the scroll view across documents and made it fill its space: a new document no longer opened at the last document's scroll offset, and the viewport no longer took the width of the last rendering.
- Fetched `http` and `https` through `FetchTransport` (Fetch over Network.framework), so plain `http` pages load, and sorted Fetch's network errors into the navigation failure reasons.

- Added keyboard scrolling: the arrows, page up and down, space and shift-space, home and end, and command-up and command-down, while the page has the focus.
- Restored the scroll position on back, forward, and reload, and navigated to fragments of the shown document by scrolling to their target without fetching; a new document with a fragment scrolls to it once laid out.
- Logged how long fetching, parsing, and rendering take, and ignored empty viewports.
- Added `SwiftEngine` and its page: loading through DocumentLoader, Style, Layout, Paint, and Raster off the main actor, a banded scrolling content view, re-layout on resize, link clicks with a pointing hand, session history, and failures sorted into the contract's reasons.
- Generated the SwiftEngine package.
