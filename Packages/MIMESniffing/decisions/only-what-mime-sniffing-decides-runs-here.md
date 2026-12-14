# Only what MIME Sniffing decides runs here

(issue 1021).
Of `parsing.any.js`'s "(Request/Response)" tests, the ones that read a body's type test extraction and serialization, which live here; the ones that expect `new Request` to throw test Fetch's header value check, and `charset-parameter.window.js` tests HTML's encoding sniffing (a `charset` in `Content-Type` beats `<meta>`), which is DocumentLoader's.
Neither package can be a dependency of this one's tests (both depend on this package), and checking them with a copy of the rule in the test would only test the copy.
DocumentLoader runs `charset-parameter.window.js` and reports it under this row, so `WPTNotRunYetTests` lists it as run (issue 1161).
The data files stay in the row until `parsing.any.js` runs whole.
