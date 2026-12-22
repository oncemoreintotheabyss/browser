# Test pages match selectors with Selectors and Style

The test target depends on Selectors and Style so that a page's `querySelector()`, `matches()`, and `closest()` work (`PageSelectors`, #2266).
Before, the pages had no selectors, and a page that queried its document ended in a `SyntaxError`, as `xhr/formdata/constructor-submitter.html` did.
`PageSelectors` matches over Style's `DOMSelectorTree`, as Style's own test pages do, rather than over an adapter of its own, so there is one adapter from the DOM to the matcher.
Rejected: a hand-written matcher for the few selectors Fetch's pages use, which would be a second selector engine.
Only the test target depends on them; `Fetch` and `WPTPageFetching` do not.
