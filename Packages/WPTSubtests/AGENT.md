# WPTSubtests

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

Counts the tests a web-platform-tests file has, so a conformance ratchet can pass the whole of a spec's suite as `upstreamTotal`, including the files it does not run yet. A testharness.js file's count is the number of subtests it registers, which only running it tells: this package runs the file in JavaScriptCore with a stand-in for testharness.js and for the window, and records each `test`, `async_test`, and `promise_test`. A reftest or any other test is one.

It does not judge any subtest, and it is a test-time tool: no product code depends on it.

## Contract

- `WPTTestFile(path:suiteFolder:)`: a test file, by its path in a web-platform-tests checkout. `kind()`, `globals()` (the scopes it runs in, from `META: global`), and `scripts()` (what it runs, in order, without the harness).
- `WPTSubtestCounter().count(_:)` gives a `WPTSubtestCount`: the subtests' `names`, and `isExact`, which is false when the count is only a lower bound, with `reasons` saying why.
- `WPTTestDirectory(path:suiteFolder:)`: a directory of the checkout. `testFiles()` finds its tests as WPT's manifest does (not in `resources`, `support`, or `tools`; not a reference, hidden, or manual; a page that is a testharness.js test or a reftest, or an `.any.js`, `.window.js`, or `.worker.js` script), and `subtestCounts()` counts each.

- `WPTSubtestCases(file:)`: ConformanceRunner's adapter for one file. Its cases are the subtests the counter finds, ID and input the name (escaped to one line for the ID, a repeat numbered); a file with none found is one case named by its path. A ratchet runs a file not run yet as a skip per case, and a hand-ported file as its ported subtests matched by name, the rest skipped.
- `WPTPortedFile(file:)`: a hand-ported file as cases. `matched(_:notPorted:)` matches the ported outcomes to upstream's subtests by name, skips the rest, and returns the ported names upstream lacks for the caller to fail on; a file with no named subtest is its ported outcomes. `padded(_:notPorted:)` is for ports named by their fixtures rather than upstream: the ported cases under the IDs given, then skips up to the count the counter finds.

The library depends on ConformanceRunner for these; its tests import only WPTSubtests, so the conformance report does not take this package for one that reports.

The count is for one global scope. An `.any.js` file runs once per scope `globals()` lists, and web-platform-tests counts each run; a caller that counts every scope multiplies.

A caller fetches what the files it counts need: `common` for helpers such as `subset-tests.js`, and `resources` plus `interfaces` for `idlharness` tests, which build their subtests from IDL.

## Conformance

None of its own: its tests run hand-written fixtures in `Tests/Fixtures/wpt`. Against web-platform-tests' `url` folder at the pinned revision, its counts matched wpt.fyi's (a newer revision) exactly for `IdnaTestV2`, `toascii`, `urlencoded-parser`, `url-setters-stripping`, `javascript-urls`, and the `urlsearchparams-*` files; the data-driven files that differ were lower by amounts that look like test data added since, which was not checked.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **A missing global is stood in for, and the file runs again from the start.** A script that reads a global the stand-in lacks stops with a `ReferenceError`, which would hide every subtest after it. Rather than list every Web API up front, the counter notes the name, defines it as an object that accepts anything, and starts over in a fresh context, up to 25 times. Rejected: evaluating scripts inside `with (proxy)`, which breaks strict-mode scripts and the sharing of `let` and `const` between scripts.
- **The stand-in DOM is empty, and iterating it makes the count a lower bound.** Elements would need the real parser and DOM; tests that build subtests from their own markup are the minority. Reading `length`, `forEach`, or an iterator of the stand-in outside a subtest's body marks the count, so a caller can tell a total from a floor. So does a script not in the suite folder, a top-level exception, and a promise test still waiting at the end.
- **Assertions pass, and bodies run.** A subtest's body may register more subtests (the `url` tests load their data in a `promise_test` and make one subtest per case), so bodies run; assertions pass so a body goes as far as it would in a browser that passes it.
- **Names, not just a number.** Ratchets list their expected failures by name, so a count that carries names can later say which subtests a package runs and which it does not.
- **Pages are read with HTMLParser's tokenizer.** It finds the scripts and the `<link rel=match>` of a page as a browser would, switching to script data, RAWTEXT, and RCDATA after the start tags that call for it. Rejected: regular expressions over markup.
- **testharness.js is replaced, not run.** The real harness drives output into the document and waits on window events; a stand-in that only counts is smaller than the window it would need.
