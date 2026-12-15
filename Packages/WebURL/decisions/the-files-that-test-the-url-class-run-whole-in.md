# The files that test the URL class run whole in JavaScriptCore

`historical.any.js`, `url-searchparams.any.js`, and `url-statics-parse.any.js` check the JavaScript `URL` object itself (object identity, read-only attributes, `TypeError`s, what the interface lacks), so they run through WPTTestharness with JavaScriptCoreEngine's `URL`, which reaches this package through the `URLParsing` seam (issue 975).
The parser and setters are this package's, so a failure is still ours or the binding's, never JavaScriptCore's.
The hand ports of the two latter files stay as plain tests of the parser, no longer reported.
The files that read the data files (`url-constructor.any.js`, `url-setters.any.js`, and the rest) stay ported: running them whole needs `fetch()` from a test server, and the ports already run every case.
Rejected: a test server in this package's tests for those, which would measure nothing new.
