# URLPattern

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

`URLPattern`, as the [WHATWG URL Pattern Standard](https://urlpattern.spec.whatwg.org/) defines it: the constructor string parser, the pattern string tokenizer and parser, the regular expressions and normalized pattern strings it generates, canonicalization through WebURL's parser, and matching.

Not in scope: the URL parser itself, which is WebURL.

## Contract

The standard's API, `Sendable` and `Hashable`:

- `URLPattern(_:baseURL:options:)` makes a pattern from a `URLPattern.Input` (`.string`, a pattern string, relative only with `baseURL`; or `.components`, a `URLPattern.Init` with an optional pattern per component and its own `baseURL`) and `URLPattern.Options` (`ignoreCase`). It throws `URLPatternError` (the standard's `TypeError`) for an invalid pattern, and for components given with a `baseURL` argument.
- `protocol`, `username`, `password`, `hostname`, `port`, `pathname`, `search`, `hash`: the normalized pattern strings. `hasRegExpGroups`.
- `exec(_:baseURL:)` returns a `URLPattern.Result` (`inputs`, and a `ComponentResult` per component: its `input` and its `groups`, an ordered list of `Group`s whose `value` is nil for a group that took no part) or nil. `test(_:baseURL:)` is whether it matched. Both throw only where `URLPattern(_:baseURL:options:)` throws for its arguments. `match(_:)` matches a `WebURL`, as other standards do.

It consumes WebURL (`WebURL`, `URLComponentCanonicalizer`, and `SpecialScheme`) and JSRegExp (`JSRegExpPattern` and `JSRegExpMatcher`). Its tests use WPTSubtests.

## Conformance

The `urlpattern` folder of web-platform-tests, reported under the name `wpt urlpattern`. `URLPatternConformanceTests` runs `urlpatterntestdata.json` as `urlpattern.any.js` does, once for it and once for its `urlpattern.https.any.js` twin, each with its own list of expected failures; `URLPatternPortedConformanceTests` ports the files whose cases are written in the script.

They run `urlpattern.any.js` (`urlpatterntestdata.json`, and its loading subtest), `urlpattern.https.any.js` (the same), `urlpattern-constructor.any.js`, `urlpattern-empty-regexp-group.html`, and `urlpattern-hasregexpgroups.any.js`. How many pass is on [the conformance site's "wpt urlpattern" page](https://oncemoreintotheabyss.github.io/browser/spec/url-and-encoding/wpt-urlpattern/).

Not run here, and reported as not run yet by `WPTURLPatternNotRunYetTests`: `urlpattern-detached-frame-regexp.html`, which needs the JavaScript bindings and a browsing context (issue 1277), and the two `tentative` pairs, `urlpattern-compare` and `urlpattern-generate`, which test API that is not in the standard (see Decisions).

`script/bootstrap` fetches the suite. Every ratchet runs on ConformanceRunner, with expected failures per upstream file in `Tests/ExpectedFailures/wpt/` at the file's path in web-platform-tests (no file while none fail); `CONFORMANCE_RATCHET=tighten` or `record` updates them.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Regular expressions run in JSRegExp** (issue 1276), the repo's ECMAScript engine, with the `v` flag (and `i` for `ignoreCase`), as the standard compiles them. It replaced the system ICU (`uregex`) and `ECMAScriptRegexpTranslator`, which rewrote `[^]` and `[]` for ICU and still differed where the data reached: an optional group whose iteration matched the empty string captured `""` instead of staying undefined (`*{}**?`), and ICU accepted syntax the `v` flag rejects (possessive quantifiers, atomic groups, `[(]`). A component keeps the compiled `JSRegExpMatcher`; equality and hashing use the source and case flag. There is no step limit, as there was none with ICU. Rejected: Swift's `Regex` and `NSRegularExpression`, other dialects.
- **Its own package** (issue 1351, moved from WebURL), so it can run its regular expressions in JSRegExp without every consumer of WebURL building a regular expression engine. Canonicalization runs WebURL's basic URL parser with a state override on a dummy URL (hostname, port, path start, opaque path, query, fragment states) through WebURL's public `URLComponentCanonicalizer`, which reports the parser's failures, as the public setters by design do not.
- The `tentative` files `urlpattern-compare` and `urlpattern-generate` stay not run: `compareComponent()` and `generate()` are proposals, not in the standard. They are counted, so the row cannot read complete while they exist upstream. Rejected: implementing API no standard defines.
- The data test is driven through `URLPatternArguments`, which stands in for the bindings' overload resolution: a second argument that is a string is the base URL, a dictionary the options. Case names are the pattern and inputs as JSON with sorted keys, because Foundation's JSON objects do not keep upstream's key order; the few cases upstream repeats get a count after their name.
- `URLPattern.Input` is an enum, `.string` or `.components`, rather than overloads of every method, so the bindings map the IDL's union onto one call. A component result's groups are an ordered list, not a dictionary, to keep the pattern's order, which JavaScript's record keeps too.
