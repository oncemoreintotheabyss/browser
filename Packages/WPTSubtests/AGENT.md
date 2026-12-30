# WPTSubtests

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

Counts the tests a web-platform-tests file has, so a conformance ratchet can pass the whole of a spec's suite as `upstreamTotal`, including the files it does not run yet.
A testharness.js file's count is the number of subtests it registers, which only running it tells: this package runs the file in JavaScriptCore with a stand-in for testharness.js and for the window, and records each `test`, `async_test`, and `promise_test`.
A reftest or any other test is one.

It does not judge any subtest, and it is a test-time tool: no product code depends on it.

## Contract

- `WPTTestFile(path:suiteFolder:)`: a test file, by its path in a web-platform-tests checkout.
  `kind()`, `globals()` (the scopes it runs in, from `META: global`), and `scripts()` (what it runs, in order, without the harness).
- `WPTSubtestCounter().count(_:)` gives a `WPTSubtestCount`: the subtests' `names`, and `isExact`, which is false when the count is only a lower bound, with `reasons` saying why.
- `WPTTestDirectory(path:suiteFolder:)`: a directory of the checkout.
  `testFiles()` finds its tests as WPT's manifest does (not in `resources`, `support`, or `tools`; not a reference, hidden, or manual; a page that is a testharness.js test or a reftest, or an `.any.js`, `.window.js`, or `.worker.js` script), and `subtestCounts()` counts each.

- `WPTSubtestCases(file:)`: ConformanceRunner's adapter for one file.
  Its cases are the subtests the counter finds, ID and input the name (escaped to one line for the ID, a repeat numbered); a file with none found is one case named by its path.
  A ratchet runs a file not run yet as a skip per case, and a hand-ported file as its ported subtests matched by name, the rest skipped.
- `WPTDirectoryCases(directory:excluding:)`: the adapter for a whole directory not run yet, reported as one record.
  Its cases are every test file's `WPTSubtestCases`, less the files `excluding` names (paths from the checkout's root, for those a ratchet runs elsewhere), counted at once.
  A case's ID is the file's path from the directory, then ` | ` and the subtest's ID when the file has named subtests; its input is the file's path from the root; its standing is `CaseStanding(webPlatformTestPath:)` of the file.
- `WPTPortedFile(file:)`: a hand-ported file as cases.
  `matched(_:notPorted:)` matches the ported outcomes to upstream's subtests by name, skips the rest, and returns the ported names upstream lacks for the caller to fail on; a file with no named subtest is its ported outcomes.
  `padded(_:notPorted:)` is for ports named by their fixtures rather than upstream: the ported cases under the IDs given, then skips up to the count the counter finds.

The library depends on ConformanceRunner for these; its tests import only WPTSubtests, so the conformance report does not take this package for one that reports.

The count is for one global scope.
An `.any.js` file runs once per scope `globals()` lists, and web-platform-tests counts each run; a caller that counts every scope multiplies.

A caller fetches what the files it counts need: `common` for helpers such as `subset-tests.js`, and `resources` plus `interfaces` for `idlharness` tests, which build their subtests from IDL.
`/resources/WebIDLParser.js`, which every `idlharness` file loads, is read from `resources/webidl2/lib/webidl2.js`, as wptserve serves it (#3779).
The stand-in window defines `Window`, which `idlharness.js` looks for before it registers an interface's member subtests (#3819); the subtests of the objects a file's setup function adds can still be missing (#3847).
It passes the folders its `script/bootstrap` fetches as `fetchedFolders` to `WPTTestFile` or `WPTTestDirectory`, so that a file outside them is read as missing even when another package has put it in the shared cache.
A caller that passes none reads every folder, and its counts can change when another package fetches more.

## Conformance

None of its own: its tests run hand-written fixtures in `Tests/Fixtures/wpt`.
Against web-platform-tests' `url` folder at the pinned revision, its counts matched wpt.fyi's (a newer revision) exactly for `IdnaTestV2`, `toascii`, `urlencoded-parser`, `url-setters-stripping`, `javascript-urls`, and the `urlsearchparams-*` files; the data-driven files that differ were lower by amounts that look like test data added since, which was not checked.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
