# WebURL

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

URL parsing and serialization as the [WHATWG URL Standard](https://url.spec.whatwg.org/) defines it: the basic URL parser with base URLs, host parsing (domains with IDNA, IPv4, IPv6, opaque hosts), the percent-encode sets, path normalization, serialization, origins, and the component setters. This is component E1 in `project/PLAN.md`.

Not in scope: `URLSearchParams` and `application/x-www-form-urlencoded`, `URLPattern`, blob URL stores, and anything that loads a URL (that is Fetch, P1).

## Contract

The package is named `WebURL` because a module named `URL` would collide with Foundation's `URL` type.

Nothing is exposed yet. The planned contract is one `Sendable` value type for a parsed URL carrying the standard's components (scheme, username, password, host, port, path, query, fragment), its serialization, and its origin. This section is updated in the same PR that adds the type.

This package consumes no other package in the repo.

## Conformance

"Done" is defined by [web-platform-tests](https://github.com/web-platform-tests/wpt), folder `url`, chiefly `url/resources/urltestdata.json`, then `setters_tests.json`, `toascii.json`, and `percent-encoding.json`.

`script/bootstrap` fetches the `url` folder at a pinned commit into `Suites/wpt` (gitignored). `script/test` runs the tests, which find the suite by a path relative to `#filePath`.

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

- Expected failures are plain text, one case name per line, in `Tests/WebURLTests/ExpectedFailures/<upstream file>.txt`. A case is named by its input (and base), with everything outside printable ASCII escaped, so a name survives upstream reordering. Rejected: case indexes, which shift when the pinned commit moves. `WEBURL_RECORD_EXPECTED_FAILURES=1 script/test` rewrites the lists.
- UTF-8 is the only output encoding. The standard lets HTML pass a legacy encoding for the query of a special URL; that needs the Encoding package and can be added as a parameter later. `percent-encoding.json` is therefore checked for its `utf-8` outputs only.
- A percent-encode set answers per UTF-8 byte, not per code point. Every set in the standard contains all non-ASCII code points, so the two are equivalent and the byte form avoids a second pass.
- Implement the standard's parser in Swift rather than wrap Foundation. Foundation matches 44% of `urltestdata.json`, and the mismatches are not a thin layer: they are in every component and in what counts as a failure. A wrapper would have to pre-parse the input to fix the scheme, host, path, and failure rules, which is the standard's state machine anyway, with Foundation's RFC 3986 behavior left underneath to work around. Rejected: wrapping `URL`; wrapping `URLComponents` (same numbers, and it has no base URL support of its own).
- The measurement stays in the test target as a test that prints its report and asserts nothing about the counts. The counts depend on the operating system's Foundation, not on this package, so pinning them would fail CI for reasons unrelated to a change here.
- Conformance suite pinned to WPT commit `81d7e265a21b36ca4e752e6359d2024d8fffba78`, fetching only the `url` folder.
- Package and module name `WebURL`. Rejected: `URL`, which collides with Foundation's `URL` in every file that imports both; `URLStandard` and `WHATWGURL`, which are longer without being clearer.
