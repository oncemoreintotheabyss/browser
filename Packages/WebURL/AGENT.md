# WebURL

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

URL parsing and serialization as the [WHATWG URL Standard](https://url.spec.whatwg.org/) defines it: the basic URL parser with base URLs, host parsing (domains with IDNA, IPv4, IPv6, opaque hosts), the percent-encode sets, path normalization, serialization, origins, and the component setters. This is component E1 in `project/PLAN.md`.

Also `URLPattern`, as the [WHATWG URL Pattern Standard](https://urlpattern.spec.whatwg.org/) defines it: the constructor string parser, the pattern string tokenizer and parser, the regular expressions and normalized pattern strings it generates, canonicalization through this package's parser, and matching.

Not in scope: `URLSearchParams` and `application/x-www-form-urlencoded`, blob URL stores, and anything that loads a URL (that is Fetch, P1).

## Contract

The package is named `WebURL` because a module named `URL` would collide with Foundation's `URL` type.

Everything public is a `Sendable`, `Hashable` value type:

- `WebURL`: a parsed URL record. `WebURL(_:base:queryEncoding:)` runs the standard's URL parser and returns nil on failure. The components are read-only and named as in the standard: `scheme`, `username`, `password`, `host`, `port`, `path`, `query`, `fragment`. Also `serialized`, `serialized(excludingFragment:)`, `isSpecial`, `includesCredentials`, `hasOpaquePath`.
- `WebURL.Host`: `.domain`, `.empty`, `.ipv4`, `.ipv6`, `.opaque`, with `serialized`.
- `WebURL.IPv4Address` and `WebURL.IPv6Address`, with `serialized`.
- `WebURL.Path`: `.opaque` or `.segments`, with `serialized`.
- `WebURL.QueryEncoding`: the protocol for the parser's optional encoding, which HTML passes for a document in a legacy encoding. One method, `encodeOrFail(_:)`, runs the Encoding Standard's "encode or fail" over a query until it ends and returns `WebURL.EncodedQueryRun`s (bytes, then the scalar value the encoding lacks, if any). A conformer wraps TextEncoding's `StreamingEncoder`; the tests hold one.
- `WebURL.Origin`, from `url.origin`: `.opaque` or `.tuple(scheme:host:port:)`, with `serialized`. It is `Sendable` but not `Equatable`; see Decisions.
- `WebURL.Attributes`, from `url.attributes`: the string attributes of the standard's `URL` JavaScript interface (`href`, `origin`, `protocol`, `username`, `password`, `host`, `hostname`, `port`, `pathname`, `search`, `hash`). All but `href` and `origin` are settable and run the interface's setters: `url.attributes.search = "q=1"` changes `url`.

A `WebURL` can only be made by the parser and changed by the standard's setters, so it is always valid and normalized, and equal URLs have equal serializations.

The URL Pattern Standard's API, also `Sendable` and `Hashable`:

- `URLPattern(_:baseURL:options:)` makes a pattern from a `URLPattern.Input` (`.string`, a pattern string, relative only with `baseURL`; or `.components`, a `URLPattern.Init` with an optional pattern per component and its own `baseURL`) and `URLPattern.Options` (`ignoreCase`). It throws `URLPatternError` (the standard's `TypeError`) for an invalid pattern, and for components given with a `baseURL` argument.
- `protocol`, `username`, `password`, `hostname`, `port`, `pathname`, `search`, `hash`: the normalized pattern strings. `hasRegExpGroups`.
- `exec(_:baseURL:)` returns a `URLPattern.Result` (`inputs`, and a `ComponentResult` per component: its `input` and its `groups`, an ordered list of `Group`s whose `value` is nil for a group that took no part) or nil. `test(_:baseURL:)` is whether it matched. Both throw only where `URLPattern(_:baseURL:options:)` throws for its arguments. `match(_:)` matches a `WebURL`, as other standards do.

This package consumes no other package in the repo (its tests use FormEncoding, TextEncoding, and WPTSubtests). It links the system ICU for IDNA and for URLPattern's regular expressions.

## Conformance

"Done" is defined by [web-platform-tests](https://github.com/web-platform-tests/wpt), folder `url`, chiefly `url/resources/urltestdata.json`, then `setters_tests.json`, `toascii.json`, and `percent-encoding.json`.

`script/bootstrap` fetches the `url` folder at a pinned commit into `Suites/wpt` (gitignored). `script/test` runs the tests, which find the suite by a path relative to `#filePath`.

### Results

These upstream files run. The test run prints the current line for each file, and [the conformance site's "wpt url" page](https://oncemoreintotheabyss.github.io/browser/spec/url-and-encoding/wpt-url/) has the numbers.

- `urltestdata.json` (including `origin`)
- `urltestdata-javascript-only.json`
- `url-origin.any.js` (the origins of both files above, and its loading subtest)
- `setters_tests.json`
- `url-setters-stripping.any.js`
- `url-searchparams.any.js` (the two subtests that link a URL and its query object)
- `url-setters-lone-surrogates.any.js`
- `url-statics-canparse.any.js`
- `url-statics-parse.any.js` (all but the object-identity subtest)
- `url-tojson.any.js`
- `failure.html` (the base argument and `href` subtests, and its loading subtest)
- `toascii.json` (URL, `host` setter, `hostname` setter)
- `IdnaTestV2.json`
- `IdnaTestV2-removed.json`
- `percent-encoding.json` (every output, as `percent-encoding.window.js`, and its loading subtest)

The expected failures are listed per upstream file in `Tests/WebURLTests/ExpectedFailures/`. The IDNA results depend on the ICU of the machine running the tests.

`ConformanceRatchet` also writes each file's counts to `.build/conformance/` under the name `wpt url`, with `Support/ConformanceResult.swift` (a copy of the repo's template), for the repo's conformance report.

`urltestdata.json` and `urltestdata-javascript-only.json` run on ConformanceRunner instead (issue 1319): its `JSONDataFile` adapter and `Ratchet`, with their expected failures in `Tests/ExpectedFailures/wpt/url/resources/` (no file while none fail) and the shared `CONFORMANCE_RATCHET=tighten` or `record` switch. The other files move to it one by one.

Not run here: the `URLSearchParams` tests (out of scope; FormEncoding runs and reports `urlencoded-parser.any.js` and the `urlsearchparams-*.any.js` files, so they are left out of this package's report), the two subtests of `url-searchparams.any.js` about the JavaScript objects, which count toward its upstream total, the subtests of `failure.html` that need a browsing context (XHR, `sendBeacon()`, `Location`, `window.open()`), which count toward its upstream total too, and `idlharness` and the other tests of the JavaScript interface itself. `WPTNotRunYetTests` reports each of these as not run yet, with its subtests counted by `WPTSubtests`, so the `wpt url` row's upstream total is the whole `url` directory's, less what FormEncoding and HTMLElements report.

### URL Pattern results

The `urlpattern` folder is reported under the name `wpt urlpattern`. `URLPatternConformanceTests` runs `urlpatterntestdata.json` as `urlpattern.any.js` does, once for it and once for its `urlpattern.https.any.js` twin, each with its own list of expected failures; `URLPatternPortedConformanceTests` ports the files whose cases are written in the script.

They run `urlpattern.any.js` (`urlpatterntestdata.json`, and its loading subtest), `urlpattern.https.any.js` (the same), `urlpattern-constructor.any.js`, `urlpattern-empty-regexp-group.html`, and `urlpattern-hasregexpgroups.any.js`. How many pass is on [the conformance site's "wpt urlpattern" page](https://oncemoreintotheabyss.github.io/browser/spec/url-and-encoding/wpt-urlpattern/).

Not run here, and reported as not run yet by `WPTURLPatternNotRunYetTests`: `urlpattern-detached-frame-regexp.html`, which needs the JavaScript bindings and a browsing context (issue 1277), and the two `tentative` pairs, `urlpattern-compare` and `urlpattern-generate`, which test API that is not in the standard (see Decisions).

### Foundation measurement

Before choosing an approach, Foundation's `URL` and `URLComponents` were run over `urltestdata.json` (915 cases, 275 of which the standard rejects). Measured on macOS 27.2 with the Xcode 27.2 SDK, at WPT commit `81d7e265a21b36ca4e752e6359d2024d8fffba78`. `Tests/WebURLTests/FoundationMeasurementTests.swift` reproduces it and prints the report.

A case matches when Foundation fails where the standard fails, or when Foundation's absolute string equals the expected `href`. A mismatch that parses on both sides is named after the first component that differs, in the order scheme, username, password, host, port, path, query, fragment.

| API | Matching | Total | Share |
| --- | ---: | ---: | ---: |
| `URL(string:relativeTo:)` | 399 | 915 | 44% |
| `URLComponents(string:)` plus `url(relativeTo:)` | 402 | 915 | 44% |

| Category of mismatch | `URL` | `URLComponents` |
| --- | ---: | ---: |
| Accepts input the standard rejects | 178 | 178 |
| Path differs | 155 | 158 |
| Host differs | 97 | 97 |
| Rejects input the standard accepts | 29 | 25 |
| Components equal, serialization differs | 13 | 13 |
| Scheme differs | 12 | 10 |
| Fragment differs | 8 | 8 |
| Port differs | 7 | 7 |
| Username differs | 7 | 7 |
| Query differs | 6 | 6 |
| Password differs | 4 | 4 |

What is behind the categories:

- Accepts what the standard rejects: Foundation follows RFC 3986 and percent-encodes or passes through hosts and ports that the standard treats as failures (forbidden host code points, invalid IPv4 and IPv6 literals, out-of-range ports, IDNA failures).
- Path: no special-scheme handling. Backslashes are not treated as slashes, dot segments and their percent-encoded forms are not removed the same way, Windows drive letters in `file:` URLs get no special treatment, a special URL with an empty path does not gain `/`, and the path percent-encode set differs.
- Host: no IPv4 number parsing (`0x7f.1`, `192.168.257`), no IPv6 compression, no lowercasing or IDNA mapping of percent-decoded hosts, no opaque-host rules for non-special schemes.
- Rejects what the standard accepts: leading and trailing C0 control or space, and tab or newline inside the input, are not stripped.
- Smaller groups: the scheme is not lowercased, default ports are not dropped, and the userinfo, query, and fragment percent-encode sets differ.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- `URLPattern` lives in this package (issue 1210). Its canonicalization runs this package's basic URL parser with a state override on a dummy URL (hostname, port, path start, opaque path, query, fragment states) and has to see the parser fail, which the public setters hide by design. Rejected: a `URLPattern` package, which would need the parser's state overrides made public for one consumer.
- URLPattern's regular expressions run on the system ICU (`uregex`, the engine behind `NSRegularExpression`), which this package already links; the library still does not import Foundation. A component keeps the expression's source and compiles it again for each match, as the IDNA handle is opened per call, so the pattern stays a `Sendable` value; the initializer compiles it once so an invalid expression throws up front, as the standard asks. Rejected: the repo's JSRegExp, which is exactly ECMAScript's semantics but would make every consumer of WebURL (Fetch, Cookies, WebSecurity, SwiftEngine, and more) build a regular expression engine; whether that is worth it is issue 1276. Rejected too: Swift's `Regex`, another dialect again, and `NSRegularExpression`, which is ICU behind Foundation.
- The standard's regular expressions are ECMAScript with the `v` flag, so `ECMAScriptRegexpTranslator` rewrites what ICU reads differently and the data reaches: `[^]` (any code point, and the segment wildcard of a component with no delimiter, `[^]+?`) becomes `[\s\S]`, `[]` becomes `(?!)`, and an escaped letter ECMAScript does not define (`\H`, `\m`) is an error, as with the `v` flag. Left to ICU, and so expected failures where the data reaches them: an optional group whose one iteration matches the empty string captures `""` in ICU but stays undefined in ECMAScript (`*{}**?`, in both `urlpattern` lists), and syntax ICU accepts and the `v` flag rejects (possessive quantifiers, atomic groups, unescaped `(` in a class). Inputs are always canonicalized to ASCII, so ICU's Unicode `\d`, `\w`, and case folding match what ECMAScript would.
- The `tentative` files `urlpattern-compare` and `urlpattern-generate` stay not run: `compareComponent()` and `generate()` are proposals, not in the standard. They are counted, so the row cannot read complete while they exist upstream. Rejected: implementing API no standard defines.
- The data test is driven through `URLPatternArguments`, which stands in for the bindings' overload resolution: a second argument that is a string is the base URL, a dictionary the options. Case names are the pattern and inputs as JSON with sorted keys, because Foundation's JSON objects do not keep upstream's key order; the few cases upstream repeats get a count after their name.
- `URLPattern.Input` is an enum, `.string` or `.components`, rather than overloads of every method, so the bindings map the IDL's union onto one call. A component result's groups are an ordered list, not a dictionary, to keep the pattern's order, which JavaScript's record keeps too.

- The `urlpattern` folder is counted here (issue 929), as its own row, `wpt urlpattern`, though `URLPattern` is not in this package's scope yet: it is built on this parser, and its data file can be run without a script engine as `urltestdata.json` is. The `.https.any.js` twins count again, as web-platform-tests counts them. Rejected: a URLPattern package created only to hold a count.
- The link between a URL and its `URLSearchParams` (issue 816) belongs to the JavaScript bindings, which hold both as objects with identity; WebURL needs no API for it. The standard's update steps are the `search` setter given the list's serialization (`url.attributes.search = params.serialized`): the serializer's output holds nothing the query state would encode, and the empty string sets the query to null and strips an opaque path's trailing spaces, as the update steps do. The other direction parses the query with `URLSearchParams("?" + query)`, because that initializer drops one leading `?`, which a query may start with. `Tests/WebURLTests/Support/LinkedURL.swift` is that link, for the ported subtests. Rejected: a package over WebURL and FormEncoding, for two lines a binding writes anyway; and a query-setting method on `WebURL`, which would duplicate the `search` setter.

- The `wpt url` row's upstream total is the whole `url` directory (issue 585). Each data file the ratchets run counts as its cases, and stands for the test file that reads it (`url-constructor.any.js` for `urltestdata.json`, and so on); every other test file is reported as not run yet with its subtests, counted by running it in JavaScriptCore through the test-only dependency on `WPTSubtests` (which brings `HTMLParser`; the library itself still depends on nothing). Each file is counted in one global scope, though web-platform-tests runs an `.any.js` file in a window and a worker: the scopes exercise the same parser, so counting both would only double the denominator. A file the counter finds no subtest in counts one, and a count that is only a lower bound (`idlharness.any.js`, whose subtests come from IDL) is reported as it is: either way the row cannot be complete while the file is not run. Rejected: leaving those files out, which hid most of the suite.
- The seven expected failures in `IdnaTestV2.json` are left to the system ICU. Each input holds a code point (U+3F8CD or U+3E8AC) that Unicode 18.0 assigned and the data, regenerated for 18.0 upstream, expects to be valid; ICU 78.1 implements Unicode 17.0, where it is unassigned, and reports `UIDNA_ERROR_DISALLOWED`. Fixing this means replacing ICU's mapping table with our own, which is the work the ICU decision avoided. Rejected: masking the disallowed error when the offending code point is unassigned in ICU, which would also accept every code point Unicode 18.0 still leaves unassigned. They will pass by themselves once the system ICU reaches Unicode 18.0, and the ratchet will then ask for the list to shrink.
- Test inputs with lone surrogates are converted to U+FFFD before parsing, in the JSON text, because a Swift `String` cannot hold a lone surrogate and Foundation's JSON parser rejects the file. This is the same conversion JavaScript's USVString applies before `new URL()` sees the string. The public API takes `String`, so a caller with UTF-16 input (the JavaScript bindings) must do that conversion too.
- The `<a>` and `<area>` variants of the upstream tests (`a-element*.html`, `a-element*.xhtml`, `url-setters-a-area.window.js`, the element two thirds of `toascii.window.js`) are run and reported by HTMLElements, which implements `HTMLHyperlinkElementUtils`, as `wpt url a and area`; this package leaves them out of its report so they are not counted twice.
- There is no `href` setter. It is the one setter of the interface that can fail (it throws a `TypeError`), and a Swift property setter cannot report that. Callers parse a new `WebURL` and replace the old one, which is all the standard's `href` setter does.
- The setters are the `set` side of the `WebURL.Attributes` properties (`url.attributes.host = "example.org"`), not methods on `WebURL`. They take the interface's strings and follow its rule that an unacceptable value is ignored without an error, so they belong with the interface's getters. Rejected: `mutating func setHost(_:)` and friends on `WebURL`, which would put two meanings of `host` and `port` on one type.
- A setter keeps whatever the parser changed before it failed, because the standard's parser modifies the URL in place. Setting `host` to `example.org:99999` changes the host and leaves the port.
- `WebURL.Origin` is not `Equatable`. Two opaque origins are never the same origin, even when computed from the same URL, and a value type has no identity to express that; a synthesized `==` would call them equal. The Security component (P5) has to mint identities for opaque origins before comparing.
- A `file:` URL has an opaque origin. The standard leaves this to the implementation and says to return an opaque origin when in doubt.
- A `blob:` URL takes its origin from the URL in its path. There is no blob URL store in this package, so the blob URL entry step of the standard is skipped; whoever owns the store (File API) will need to pass the entry in.
- Lint limits shape the parser's layout: the state machine is one `URLParser` struct with its states in extensions, one file per group of states, and the state dispatch is split across three functions because SwiftLint counts every `case` toward a function's complexity limit of 10. Rejected: disabling the rule inline, which would weaken a shared check.
- The JavaScript-facing strings live in a separate view, `WebURL.Attributes`, not on `WebURL` itself. The interface's `host` (host plus port) and `port` (a string) would otherwise collide with the record's `host` and `port`. Bindings read `url.attributes`; engine code reads the record.
- `WebURL`'s components are read-only outside the package. Public setters on the record would let a caller build a URL the parser could never produce; changes go through the standard's setter algorithms instead.
- The parser works on an array of Unicode scalars with an integer pointer, and keeps the standard's "decrease pointer by 1" arithmetic as written. Rejected: restructuring into a hand-optimized scanner, which would be faster but could no longer be checked against the standard line by line. Correct before fast.
- Strings are walked by Unicode scalar or UTF-8 byte, never by `Character`. A `Character` is a grapheme cluster, so `[` followed by a combining mark, or CR LF, would compare wrongly.
- Validation errors are not reported. The standard's validation errors never change the result; a parser that returns them can be added when a consumer (DevTools, a linter) needs them.
- A new ICU IDNA handle is opened for each non-ASCII domain and closed after. Rejected: a shared static handle, which needs `@unchecked Sendable` for a saving that does not show up in the test run. ASCII domains never reach ICU, because the standard lowercases them and skips Unicode ToASCII.
- IDNA uses the system ICU: `uidna_openUTS46` and `uidna_nameToASCII` from the `ICU` module, present in `usr/include/unicode/uidna.h` of both the macOS 27.2 and iOS 27.2 SDKs. Options: `UIDNA_CHECK_BIDI`, `UIDNA_CHECK_CONTEXTJ`, `UIDNA_NONTRANSITIONAL_TO_ASCII`, `UIDNA_NONTRANSITIONAL_TO_UNICODE`, and no `UIDNA_USE_STD3_RULES`. ICU has no switches for CheckHyphens or VerifyDnsLength, so the errors those produce (empty label, label or name too long, leading or trailing hyphen, hyphens in positions 3 and 4) are masked out afterwards, as the standard sets both to false. Rejected: writing UTS #46 mapping tables and Punycode by hand.
- The host types are nested in `WebURL` (`WebURL.Host`, `WebURL.IPv4Address`, `WebURL.IPv6Address`). The module and its main type share a name, so `WebURL.Host` written in another package always resolves to the nested type; top-level types could not be qualified by module name. Nesting also keeps `IPv4Address` and `IPv6Address` from colliding with the Network framework's types.
- The empty host is its own case, `WebURL.Host.empty`, and `.opaque` is never the empty string, so there is one representation for it.
- Expected failures are plain text, one case name per line, in `Tests/WebURLTests/ExpectedFailures/<upstream file>.txt`. A case is named by its input (and base), with everything outside printable ASCII escaped, so a name survives upstream reordering. Rejected: case indexes, which shift when the pinned commit moves. `WEBURL_RECORD_EXPECTED_FAILURES=1 script/test` rewrites the lists.
- The parser's legacy query encoding is a protocol, `WebURL.QueryEncoding`, not a dependency on TextEncoding, so the library still consumes no package; whoever holds the document's encoding (HTML, the loader) supplies the conformer. Its method takes the whole query and returns every run at once, because "percent-encode after encoding" needs one encoder for the whole query (ISO-2022-JP's has state). Rejected: a parameter of type `TextEncoding.Encoding`, which would make every consumer of WebURL build TextEncoding. The setters never pass an encoding, as the `URL` interface is always UTF-8.
- A percent-encode set answers per UTF-8 byte, not per code point. Every set in the standard contains all non-ASCII code points, so the two are equivalent and the byte form avoids a second pass.
- Implement the standard's parser in Swift rather than wrap Foundation. Foundation matches 44% of `urltestdata.json`, and the mismatches are not a thin layer: they are in every component and in what counts as a failure. A wrapper would have to pre-parse the input to fix the scheme, host, path, and failure rules, which is the standard's state machine anyway, with Foundation's RFC 3986 behavior left underneath to work around. Rejected: wrapping `URL`; wrapping `URLComponents` (same numbers, and it has no base URL support of its own).
- The measurement stays in the test target as a test that prints its report and asserts nothing about the counts. The counts depend on the operating system's Foundation, not on this package, so pinning them would fail CI for reasons unrelated to a change here.
- Conformance suite pinned to WPT commit `81d7e265a21b36ca4e752e6359d2024d8fffba78`, fetching the `url` folder, and `common`, `interfaces`, and `resources` for the scripts its test files include.
- Package and module name `WebURL`. Rejected: `URL`, which collides with Foundation's `URL` in every file that imports both; `URLStandard` and `WHATWGURL`, which are longer without being clearer.
