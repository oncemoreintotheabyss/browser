# The embedded-enforcement tests arrays are read by running the page in JavaScriptCore

(issue 1610).
The `content-security-policy/embedded-enforcement/` pages build their `tests` arrays with script: `IframeLoad` constants, `getOrigin()`, and a 4,097-byte value made with `Array.from`.
The tests read them by running the helper and the page's inline scripts in a `JSContext`, with `async_test` and `subsetTest` doing nothing and the helper's origins written out as wptserve serves them, then `JSON.stringify(tests)`.
Rejected: porting the arrays to a fixture by hand, which copies a few hundred cases and their names and drifts when upstream changes; and reading them with JSParser, which cannot evaluate the computed values.
JavaScriptCore is the system framework, as the root rules allow in tests; no DOM or page runs.
