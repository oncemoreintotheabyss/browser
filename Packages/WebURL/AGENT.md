# WebURL

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

URL parsing and serialization as the [WHATWG URL Standard](https://url.spec.whatwg.org/) defines it: the basic URL parser with base URLs, host parsing (domains with IDNA, IPv4, IPv6, opaque hosts), the percent-encode sets, path normalization, serialization, origins, and the component setters.
This is component E1 in `project/PLAN.md`.

Not in scope: the [URL Pattern Standard](https://urlpattern.spec.whatwg.org/), which is the `URLPattern` package, built on this parser; `URLSearchParams` and `application/x-www-form-urlencoded`, blob URL stores, and anything that loads a URL (that is Fetch, P1).

## Contract

The package is named `WebURL` because a module named `URL` would collide with Foundation's `URL` type.

Everything public is a `Sendable`, `Hashable` value type:

- `WebURL`: a parsed URL record.
  `WebURL(_:base:queryEncoding:)` runs the standard's URL parser and returns nil on failure.
  The components are read-only and named as in the standard: `scheme`, `username`, `password`, `host`, `port`, `path`, `query`, `fragment`.
  Also `serialized`, `serialized(excludingFragment:)`, `isSpecial`, `includesCredentials`, `hasOpaquePath`.
- `WebURL.Host`: `.domain`, `.empty`, `.ipv4`, `.ipv6`, `.opaque`, with `serialized`.
  `WebURL.Host(parsing:)` runs the host parser as for a special URL, nil on failure, for algorithms that host-parse a bare string.
- `WebURL.IPv4Address` and `WebURL.IPv6Address`, with `serialized`.
- `WebURL.Path`: `.opaque` or `.segments`, with `serialized`.
- `WebURL.QueryEncoding`: the protocol for the parser's optional encoding, which HTML passes for a document in a legacy encoding.
  One method, `encodeOrFail(_:)`, runs the Encoding Standard's "encode or fail" over a query until it ends and returns `WebURL.EncodedQueryRun`s (bytes, then the scalar value the encoding lacks, if any).
  A conformer wraps TextEncoding's `StreamingEncoder`; the tests hold one.
- `WebURL.Origin`, from `url.origin`: `.opaque` or `.tuple(scheme:host:port:)`, with `serialized`.
  It is `Sendable` but not `Equatable`; see Decisions.
- `WebURL.Attributes`, from `url.attributes`: the string attributes of the standard's `URL` JavaScript interface (`href`, `origin`, `protocol`, `username`, `password`, `host`, `hostname`, `port`, `pathname`, `search`, `hash`).
  All but `href` and `origin` are settable and run the interface's setters: `url.attributes.search = "q=1"` changes `url`.

A `WebURL` can only be made by the parser and changed by the standard's setters, so it is always valid and normalized, and equal URLs have equal serializations.

For pages: `PageURLs`, in a product of its own, `DocumentURLs`, is `ScriptEngineInterface`'s `URLParsing` over this parser, which a page's `URL`, `Request`, and `location` go through.

For the `URLPattern` package:

- `URLComponentCanonicalizer`: the basic URL parser run on one piece of a URL with a state override on a dummy URL, the URL parser half of the URL Pattern Standard's encoding callbacks.
  `scheme(_:)`, `hostname(_:)`, `port(_:scheme:)`, and `opaquePath(_:)` return nil where the parser fails; `username(_:)`, `password(_:)`, `path(_:)`, `query(_:)`, and `fragment(_:)` cannot fail.
- `SpecialScheme`: the special schemes, `init?(_:)` from a scheme, and `defaultPort`.

This package consumes only Infra, for its code point classes (its tests use FormEncoding, TextEncoding, and WPTSubtests).
It links the system ICU for IDNA.

## Conformance

"Done" is defined by [web-platform-tests](https://github.com/web-platform-tests/wpt), folder `url`, chiefly `url/resources/urltestdata.json`, then `setters_tests.json`, `toascii.json`, and `percent-encoding.json`.

`script/bootstrap` fetches the `url` folder at a pinned commit into `Suites/wpt` (gitignored).
`script/test` runs the tests, which find the suite by a path relative to `#filePath`.

### Results

These upstream files run.
The test run prints the current line for each file, and [the conformance site's "wpt url" page](https://oncemoreintotheabyss.github.io/browser/spec/url/wpt-url/) has the numbers.

- `urltestdata.json` (including `origin`)
- `urltestdata-javascript-only.json`
- `url-origin.any.js` (the origins of both files above, and its loading subtest)
- `setters_tests.json`
- `url-setters-stripping.any.js`
- `url-searchparams.any.js` (run whole)
- `url-setters-lone-surrogates.any.js`
- `url-statics-canparse.any.js`
- `url-statics-parse.any.js` (run whole)
- `url-tojson.any.js`
- `historical.any.js` (run whole; its `location` subtest only where there is one)
- `failure.html` (the base argument and `href` subtests, and its loading subtest)
- `toascii.json` (URL, `host` setter, `hostname` setter)
- `IdnaTestV2.json`
- `IdnaTestV2-removed.json`
- `percent-encoding.json` (every output, as `percent-encoding.window.js`, and its loading subtest)

Every ratchet runs on ConformanceRunner.
The expected failures are listed per upstream file in `Tests/ExpectedFailures/wpt/`, at the file's path in web-platform-tests (no file while none fail), and the shared `CONFORMANCE_RATCHET=tighten` or `record` switch updates them.
The IDNA results depend on the ICU of the machine running the tests.

`urltestdata.json` and `urltestdata-javascript-only.json` run through ConformanceRunner's `JSONDataFile` adapter.
The files marked "run whole" test the JavaScript `URL` class itself: `URLPageTests` runs them through WPTTestharness, in JavaScriptCore, whose `URL` reaches this package through `PageURLs` and whose `URLSearchParams` reaches FormEncoding through `PageForms` (a test-only dependency), and matches their subtests to upstream's by name.
The other files go through `ConformanceRatchet`, which hands their outcomes to a `Ratchet`: a file's tests not run are skipped as `not ported N` up to its upstream total, and a repeated name is numbered.

Not run here: the `URLSearchParams` tests (out of scope; FormEncoding runs and reports `urlencoded-parser.any.js` and the `urlsearchparams-*.any.js` files, so they are left out of this package's report), the XHR, `sendBeacon()`, `window.open()`, and `Location` subtests of `failure.html`, which Fetch runs against wptserve and reports in the "wpt url" row (#2040, #2121, #2360), so they are left out of this package's share of the file, `idlharness.any.js`, which fetches the IDL it tests from wptserve, so Fetch runs and reports it in the "wpt url" row (#1608), and the files that need a browsing context (`data-uri-fragment.html`, `javascript-urls.window.js`).
`WPTNotRunYetTests` reports each of these as not run yet, with its subtests counted by `WPTSubtests`, so the `wpt url` row's upstream total is the whole `url` directory's, less what FormEncoding and HTMLElements report.
Subtests are counted from scripts read only from the folders `script/bootstrap` fetches (`WPTNotRunYetTests.fetchedFolders`); a file whose helper lies outside them counts as a lower bound.

### Foundation measurement

Before choosing an approach, Foundation's `URL` and `URLComponents` were run over `urltestdata.json` (915 cases, 275 of which the standard rejects).
Measured on macOS 27.2 with the Xcode 27.2 SDK, at WPT commit `81d7e265a21b36ca4e752e6359d2024d8fffba78`.
`Tests/WebURLTests/FoundationMeasurementTests.swift` reproduces it and prints the report.

A case matches when Foundation fails where the standard fails, or when Foundation's absolute string equals the expected `href`.
A mismatch that parses on both sides is named after the first component that differs, in the order scheme, username, password, host, port, path, query, fragment.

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
- Path: no special-scheme handling.
  Backslashes are not treated as slashes, dot segments and their percent-encoded forms are not removed the same way, Windows drive letters in `file:` URLs get no special treatment, a special URL with an empty path does not gain `/`, and the path percent-encode set differs.
- Host: no IPv4 number parsing (`0x7f.1`, `192.168.257`), no IPv6 compression, no lowercasing or IDNA mapping of percent-decoded hosts, no opaque-host rules for non-special schemes.
- Rejects what the standard accepts: leading and trailing C0 control or space, and tab or newline inside the input, are not stripped.
- Smaller groups: the scheme is not lowercased, default ports are not dropped, and the userinfo, query, and fragment percent-encode sets differ.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
