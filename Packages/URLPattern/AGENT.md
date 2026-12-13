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

It consumes WebURL: `WebURL`, `URLComponentCanonicalizer`, and `SpecialScheme`. Its tests use WPTSubtests. It links the system ICU for its regular expressions.

## Conformance

The `urlpattern` folder of web-platform-tests, reported under the name `wpt urlpattern`. `URLPatternConformanceTests` runs `urlpatterntestdata.json` as `urlpattern.any.js` does, once for it and once for its `urlpattern.https.any.js` twin, each with its own list of expected failures; `URLPatternPortedConformanceTests` ports the files whose cases are written in the script.

They run `urlpattern.any.js` (`urlpatterntestdata.json`, and its loading subtest), `urlpattern.https.any.js` (the same), `urlpattern-constructor.any.js`, `urlpattern-empty-regexp-group.html`, and `urlpattern-hasregexpgroups.any.js`. How many pass is on [the conformance site's "wpt urlpattern" page](https://oncemoreintotheabyss.github.io/browser/spec/url-and-encoding/wpt-urlpattern/).

Not run here, and reported as not run yet by `WPTURLPatternNotRunYetTests`: `urlpattern-detached-frame-regexp.html`, which needs the JavaScript bindings and a browsing context (issue 1277), and the two `tentative` pairs, `urlpattern-compare` and `urlpattern-generate`, which test API that is not in the standard (see Decisions).

`script/bootstrap` fetches the suite. Every ratchet runs on ConformanceRunner, with expected failures per upstream file in `Tests/ExpectedFailures/wpt/` at the file's path in web-platform-tests (no file while none fail); `CONFORMANCE_RATCHET=tighten` or `record` updates them.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Its own package** (issue 1351, moved from WebURL), so it can run its regular expressions in JSRegExp (issue 1276) without every consumer of WebURL building a regular expression engine. Canonicalization runs WebURL's basic URL parser with a state override on a dummy URL (hostname, port, path start, opaque path, query, fragment states) through WebURL's public `URLComponentCanonicalizer`, which reports the parser's failures, as the public setters by design do not.
- The regular expressions run on the system ICU (`uregex`, the engine behind `NSRegularExpression`); the library does not import Foundation. A component keeps the expression's source and compiles it again for each match, so the pattern stays a `Sendable` value; the initializer compiles it once so an invalid expression throws up front, as the standard asks. Rejected: Swift's `Regex`, another dialect again, and `NSRegularExpression`, which is ICU behind Foundation. Whether to move to JSRegExp, which is exactly ECMAScript's semantics, is issue 1276.
- The standard's regular expressions are ECMAScript with the `v` flag, so `ECMAScriptRegexpTranslator` rewrites what ICU reads differently and the data reaches: `[^]` (any code point, and the segment wildcard of a component with no delimiter, `[^]+?`) becomes `[\s\S]`, `[]` becomes `(?!)`, and an escaped letter ECMAScript does not define (`\H`, `\m`) is an error, as with the `v` flag. Left to ICU, and so expected failures where the data reaches them: an optional group whose one iteration matches the empty string captures `""` in ICU but stays undefined in ECMAScript (`*{}**?`, in both `urlpattern` lists), and syntax ICU accepts and the `v` flag rejects (possessive quantifiers, atomic groups, unescaped `(` in a class). Inputs are always canonicalized to ASCII, so ICU's Unicode `\d`, `\w`, and case folding match what ECMAScript would.
- The `tentative` files `urlpattern-compare` and `urlpattern-generate` stay not run: `compareComponent()` and `generate()` are proposals, not in the standard. They are counted, so the row cannot read complete while they exist upstream. Rejected: implementing API no standard defines.
- The data test is driven through `URLPatternArguments`, which stands in for the bindings' overload resolution: a second argument that is a string is the base URL, a dictionary the options. Case names are the pattern and inputs as JSON with sorted keys, because Foundation's JSON objects do not keep upstream's key order; the few cases upstream repeats get a count after their name.
- `URLPattern.Input` is an enum, `.string` or `.components`, rather than overloads of every method, so the bindings map the IDL's union onto one call. A component result's groups are an ordered list, not a dictionary, to keep the pattern's order, which JavaScript's record keeps too.
