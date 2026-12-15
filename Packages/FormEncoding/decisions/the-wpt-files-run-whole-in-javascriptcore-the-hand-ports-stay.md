# The WPT files run whole in JavaScriptCore; the hand ports stay as direct checks

The `urlencoded-parser.any.js` and `urlsearchparams-*.any.js` files run whole through WPTTestharness (issue 975), with JavaScriptCoreEngine's `URLSearchParams`, `URL`, `Request`, and `Response` reaching this package, WebURL, Fetch, and MIMESniffing through `DocumentHost` seams, so the row measures what a page gets, binding included.
They were first ported by hand, because there was no binding: a port writes the arguments as WebIDL would convert them, so subtests about the binding (prototypes, records, iterators, `TypeError`s) were left out.
The ports stay, no longer reported, as checks of this package's `URLSearchParams` that need no engine.
The page tests depend on Fetch for its header rules, which `Request` and `Response` need; SwiftPM accepts the package-level cycle (Fetch's tests depend on this package) because no target depends on itself.
Rejected: having Fetch report `urlencoded-parser.any.js`, which would split one file's row between two packages.
