# URLPattern

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

`URLPattern`, as the [WHATWG URL Pattern Standard](https://urlpattern.spec.whatwg.org/) defines it: the constructor string parser, the pattern string tokenizer and parser, the regular expressions and normalized pattern strings it generates, canonicalization through WebURL's parser, and matching.

Not in scope: the URL parser itself, which is WebURL.

## Contract

The standard's API, `Sendable` and `Hashable`:

- `URLPattern(_:baseURL:options:)` makes a pattern from a `URLPattern.Input` (`.string`, a pattern string, relative only with `baseURL`; or `.components`, a `URLPattern.Init` with an optional pattern per component and its own `baseURL`) and `URLPattern.Options` (`ignoreCase`).
  It throws `URLPatternError` (the standard's `TypeError`) for an invalid pattern, and for components given with a `baseURL` argument.
- `protocol`, `username`, `password`, `hostname`, `port`, `pathname`, `search`, `hash`: the normalized pattern strings.
  `hasRegExpGroups`.
- `exec(_:baseURL:)` returns a `URLPattern.Result` (`inputs`, and a `ComponentResult` per component: its `input` and its `groups`, an ordered list of `Group`s whose `value` is nil for a group that took no part) or nil.
  `test(_:baseURL:)` is whether it matched.
- Proposed, not in the standard (see Decisions): `URLPattern.compareComponent(_:_:_:)`, -1, 0, or 1 for how specific one `URLPattern.Component` of two patterns is, and `generate(_:groups:)`, the component's pattern with its named groups filled in, or a `URLPatternError`.
  Both throw only where `URLPattern(_:baseURL:options:)` throws for its arguments.
  `match(_:)` matches a `WebURL`, as other standards do.

It consumes WebURL (`WebURL`, `URLComponentCanonicalizer`, and `SpecialScheme`), JSRegExp (`JSRegExpPattern` and `JSRegExpMatcher`), and Infra (its code point classes).
Its tests use WPTSubtests, WPTTestharness with JavaScriptCoreEngine to run pages whole, and Fetch's `WPTPageFetching` for the pages' `fetch()`.

## Conformance

The `urlpattern` folder of web-platform-tests, reported under the name `wpt urlpattern`.
Every file runs whole, through WPTTestharness in JavaScriptCore with this package behind the page's `URLPattern` class.
`URLPatternPageTests` runs the files whose cases are written in the script: `urlpattern-constructor.any.js`, `urlpattern-empty-regexp-group.html`, and `urlpattern-hasregexpgroups.any.js`.
`URLPatternServedPageTests` runs the files that `fetch()` their data file from `resources/`: `urlpattern.any.js`, its `urlpattern.https.any.js` twin, and the `tentative` files for the proposed `compareComponent()` and `generate()`, `urlpattern-compare.tentative.any.js`, its `.https` twin, and `urlpattern-generate.tentative.any.js`.
Their `fetch()` goes to this run's wptserve through Fetch's `WPTPageFetcher`, so `script/test` runs the tests under `../../script/wpt-server`, and the suite skips itself under a plain `swift test`.
How many pass is on [the conformance site's "wpt urlpattern" page](https://oncemoreintotheabyss.github.io/browser/spec/url/wpt-urlpattern/).

Not run here, and reported as not run yet by `WPTURLPatternNotRunYetTests`: `urlpattern-detached-frame-regexp.html`, which needs the JavaScript bindings and a browsing context (issue 1277).
Subtests are counted from scripts read only from the folders `script/bootstrap` fetches (`WPTURLPatternNotRunYetTests.fetchedFolders`); a file whose helper lies outside them counts as a lower bound.

`script/bootstrap` fetches the suite.
Every ratchet runs on ConformanceRunner, with expected failures per upstream file in `Tests/ExpectedFailures/wpt/` at the file's path in web-platform-tests (no file while none fail); `CONFORMANCE_RATCHET=tighten` or `record` updates them.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
