# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added keyboard scrolling: the arrows, page up and down, space and shift-space, home and end, and command-up and command-down, while the page has the focus.
- Restored the scroll position on back, forward, and reload, and navigated to fragments of the shown document by scrolling to their target without fetching; a new document with a fragment scrolls to it once laid out.
- Logged how long fetching, parsing, and rendering take, and ignored empty viewports.
- Added `SwiftEngine` and its page: loading through DocumentLoader, Style, Layout, Paint, and Raster off the main actor, a banded scrolling content view, re-layout on resize, link clicks with a pointing hand, session history, and failures sorted into the contract's reasons.
- Generated the SwiftEngine package.
