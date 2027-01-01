# Test pages match selectors with Selectors and Style

The test target depends on Style's `PageStyle` so that a page's `querySelector()`, `matches()`, and `closest()` work (`PageSelectors`, #2266).
Before, the pages had no selectors, and a page that queried its document ended in a `SyntaxError`, as `xhr/formdata/constructor-submitter.html` did.
`PageSelectors` is the one every package's pages and the app use, over Selectors and Style's `DOMSelectorTree`, so there is one adapter from the DOM to the matcher (#4015).
Rejected: a hand-written matcher for the few selectors Fetch's pages use, which would be a second selector engine.
Only the test target depends on it; `Fetch` and `WPTPageFetching` do not.
