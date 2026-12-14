# WPTTestharness

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

ConformanceRunner's adapter for web-platform-tests' testharness.js pages (issue 1343): it runs a test page as a browser would, parsed by `DocumentParser`, its scripts run by `PageScripts` in a realm of any `PageScriptEngine` with the DOM bindings reaching the page through a `DocumentHost`, and judged by upstream's own `testharness.js`. Only the page's JavaScript is borrowed (JavaScriptCore, until the project's engine implements `ScriptEngineInterface`); parsing, the DOM, selectors, and style are ours, so a failure is ours.

A test-time tool: a package with a ratchet depends on it from its test target, as on ConformanceRunner.

A `.any.js` or `.window.js` file runs in a window, in the page the server would wrap it in (`ScriptTestPage`, after wptserve's `any.html` and `window.html` templates: its `META: title` and `META: script` lines, and `self.GLOBAL`); its worker and shadow-realm variants do not.

Not here yet: serving pages (wptserve, issue 1003), so pages that need the server's substitutions, headers, or other windows do not run; XHTML pages, which need an XML parser; `test_driver`; and the harness's output into the page.

## Contract

- `TestharnessPage(path:root:resources:)`: a page by its path in a checkout whose root folder is `root`. `resources`, when given, is where `/resources/` is, for pages kept outside a checkout (this package's fixtures).
- `run(engine:selectors:computedStyle:headerRules:urls:)` runs it to the harness's completion and returns `TestharnessResults`: the harness status and message, each subtest's name, status, and message, and the exceptions page scripts did not catch. `headerRules` and `urls`, when given, are the page's Fetch header rules and URL parser, for the `Headers`, `Response`, and `Request` classes.
- `run(engine:selectors:computedStyle:headerRules:urls:fetcher:) async`: the same, with the page's `fetch()` going to the caller's `ResourceFetching` (Fetch's tests back it with Fetch against wptserve).
- `TestharnessResults.caseResults`: ConformanceRunner `CaseResult`s for `Ratchet.check(_:)`, one per subtest by name, plus `TestharnessResults.harnessCaseID` when the harness errored, timed out, never completed, or a script threw.

The caller supplies the engine (`JavaScriptCoreEngine` today) and the page's `SelectorParsing` and `ComputedStyleReading`, built on `Selectors` and `Style`; this package depends on neither.

Consumed: ConformanceRunner, `DOM`, `DocumentParser`, `PageScripts`, and `ScriptEngineInterface`.

## Conformance

None of its own: it is how other packages run theirs. Its tests run the pages in `Tests/Fixtures/wpt/` with JavaScriptCore and the `testharness.js` that `script/bootstrap` fetches at the commit the other packages use.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **A fetch's answer runs before the virtual clock moves.** `PageFetches` holds each answer from the caller's fetcher and the run hands it to the realm as a task; while a fetch waits for its answer, no timer fires, so a page that fetches and then times out does so on the same virtual clock as one that does not fetch. A test that races a timer against a slow fetch therefore always sees the fetch win. Only the `async` run takes a fetcher: the synchronous one cannot wait for a network, and its callers (Selectors, Style, Fetch's class tests) need none. Rejected: spinning the main run loop inside the synchronous run.

- **Results come back through the console.** This package's `testharnessreport.js`, served in place of upstream's as a browser's runner serves its own, turns output off and writes the results as one marked line of JSON; the adapter reads it from the realm's console sink. `ScriptEngineInterface` has no way to read a script's values back, by design, and needs none for this.
- **Timers run on a virtual clock.** `VirtualTimers` fires due timers in order of their deadlines and jumps the clock to the next one, so a page that waits costs nothing and runs the same every time; the harness's own timeout fires in the same time, so a subtest that never ends times out. Rejected: `EventLoop`'s `DeterministicHost`, which gives timers to the engine only while the loop runs it, so a script run from the parser could not start one.
- **`DOMContentLoaded` and `load` are fired by a script the adapter runs after parsing.** The engine fires no events of its own yet (issue 421); this is the one place the adapter acts for the browser.
- **An uncaught exception in a page script errors the page.** A browser reports it to the harness, which errors; the realm hands it to the caller instead, so the adapter adds the harness case. A `TypeError` from an API the bindings lack is a failure of ours, not a skip.
