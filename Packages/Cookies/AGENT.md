# Cookies

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

HTTP cookies as the current cookie draft defines them: [draft-ietf-httpbis-rfc6265bis-22](https://datatracker.ietf.org/doc/draft-ietf-httpbis-rfc6265bis/22/) (December 2025), the revision that obsoletes RFC 6265. Section numbers in this package refer to that revision. This is component P3 in `project/PLAN.md`.

In scope: parsing a `Set-Cookie` header (5.6) with its dates (5.1.1), the storage model (5.7), and the retrieval algorithm that builds the `Cookie` header (5.8). The cookie name prefixes follow [draft-ietf-httpbis-layered-cookies](https://httpwg.org/http-extensions/draft-ietf-httpbis-layered-cookies.html) instead (see Decisions).

Not in scope: deciding a request's same-site status from documents and workers (5.2; the caller knows its documents), `document.cookie` itself (HTML), cookie partitioning (CHIPS), and the user's cookie policy.

## Contract

Exposed, all `Sendable`:

- `CookieStore`, the protocol every store implements; every method is `async throws`. `receive(setCookie:for:) -> Cookie?` parses one `Set-Cookie` value (5.6) and runs the storage model (5.7), returning the stored cookie, or nil when ignored. `cookieString(for:) -> String` is the `Cookie` header value for a request (5.8.3), empty when no cookie applies, and updates last-access-times. Also `cookies() -> [Cookie]`, `endSession()` (drop session cookies: "the current session is over"), and `removeAll()`.
- `InMemoryCookieStore(clock:publicSuffixList:limits:)`, an actor, for private browsing and other packages' tests.
- `SQLiteCookieStore(url:clock:publicSuffixList:limits:)`, an actor over one SQLite database file, the persistent store; it throws `SQLiteError` when the file cannot be opened or comes from a newer schema. It keeps session cookies until `endSession()`, which the app calls when it decides the session is over (at launch, unless it restores the last session).
- `CookieRequest(url:sameSiteStatus:api:method:isTopLevelNavigation:)`: the request a cookie arrives with or is retrieved for. `api` is `CookieAPI.http` (default) or `.nonHTTP` (`document.cookie`); `method` defaults to `GET`.
- `SameSiteStatus` (`.sameSite`, `.crossSite`), with `init(url:siteForCookies:publicSuffixList:)` for 5.2 step 2 (nil site for cookies: no client, same-site).
- `Site(_ origin:publicSuffixList:)`: HTML's "obtain a site" for a tuple origin (scheme and registrable domain).
- `Cookie`: the stored fields of 5.7 (`name`, `value`, `expiryTime`, `domain`, `path`, `creationTime`, `lastAccessTime`, `isPersistent`, `isHostOnly`, `isSecureOnly`, `isHTTPOnly`, `sameSite`). `SameSite`: `.default`, `.lax`, `.none`, `.strict`.
- `CookieClock` (`now()`) and `SystemCookieClock`; `CookieStoreLimits(cookiesPerDomain:cookies:)`.
- `PublicSuffixList`: `bundled`, `init(_ text:)`, `publicSuffix(of:)`, `isPublicSuffix(_:)`, `registrableDomain(of:)`, over ASCII hosts as `WebURL` holds them.

Cookie names, values, paths, and `Set-Cookie` and `Cookie` header values are byte strings carried as `String`s whose code points are the bytes, the isomorphic form `Fetch` uses for header values.

Consumed: `WebURL` (URLs, hosts, origins, and its IDNA for the list's Unicode rules). Foundation and the SDK's `SQLite3` module from the system.

### For Fetch

In HTTP-network-or-cache fetch, when credentials are included, before sending: `let value = try await store.cookieString(for: request)` and, if `value` is not empty, append (`Cookie`, `value`) to the request's header list. After the response arrives (not for a 1xx), for each `Set-Cookie` value separately (never combined): `try await store.receive(setCookie: value, for: request)`. The `CookieRequest` for both is the request's current URL, `SameSiteStatus(url: currentURL, siteForCookies: client's site for cookies, or nil when there is no client)`, `api: .http`, the current method, and `isTopLevelNavigation` true for a navigation request of a top-level traversable. Each redirect hop is a new request: store that hop's `Set-Cookie`s against that hop's URL before following it.

## Conformance

Run `script/bootstrap` once, then `script/test`. Suites, pinned in `script/bootstrap`:

- [http-state](https://github.com/abarth/http-state) at `155e45c6168e6de2eb727193010fd12e3c789185`, its last commit (2017; the repository is still at that address and not archived). It has no license file; its README says every contribution is an IETF Contribution under the IETF's Note Well. It is fetched at test time and never committed.
- [publicsuffix/list](https://github.com/publicsuffix/list) `tests/`, at the commit of the bundled list.

| Upstream | Passing | Total |
| --- | ---: | ---: |
| http-state `tests/data/parser` | 195 | 222 |
| http-state `tests/data/dates/examples.json` | 15 | 15 |
| http-state `tests/data/dates/bsd-examples.json` | 55 | 55 |
| publicsuffix-list `tests/tests.txt` | 78 | 78 |

The parser tests run as the suite's own server runs them (`HTTPStateParserTests` says how), with a clock fixed at the pinned commit's date. All 27 expected failures, in `Tests/ExpectedFailures/http-state/tests/data/parser.txt`, are places where the corpus expects RFC 6265 and draft 22 says otherwise:

- A name-value pair without `=`, or with an empty name (`foo`, `=x`, `=a=bar`, `"foo;bar"=baz`): RFC 6265 5.2 ignored the cookie; draft 22 5.6 step 3 makes it a cookie with an empty name, sent as its value alone (5.8.3 step 6), and two such cookies replace each other. 0004, 0021, 0023 to 0028, chromium0009, chromium0010, chromium0012, mozilla0012, mozilla0014 to mozilla0017, name0017, name0023, name0025, name0028, name0031 to name0033.
- A control character in the value (`AAA=BB` then NUL or CR): the corpus expects the value cut at it; draft 22 5.6 step 1 ignores the whole string. disabled-chromium0022, disabled-chromium0023.
- An empty `Domain` after a real one (`domain=foo.example.org; domain=`): RFC 6265 5.2.3 ignored an empty `Domain`; draft 22 5.6.3 keeps it, so the last `Domain` is empty and the cookie is host-only. optional-domain0042.
- A percent-encoded request path (`/cookie-parser-result/f%6Fo/bar` against `Path=/cookie-parser-result/foo/bar`): the corpus expects decoding; draft 22 5.6 says not to decode and 5.1.4 compares octets. disabled-path0029.

web-platform-tests `cookies/` is driven by scripts and a server, so its data-shaped cases are ported, from WPT commit `81d7e265a21b36ca4e752e6359d2024d8fffba78` (the repo's pin). The case arrays of the files that call `httpCookieTest`, `httpRedirectCookieTest`, and `domCookieTest` (`name/name.html`, `value/value.html`, `encoding/charset.html`, `size/attributes.www.sub.html`, `ordering/ordering.sub.html`, and the `attributes/` files `invalid.html`, `max-age.html`, `path.html`, `path-redirect.html`, `expires.html`, `secure.https.html`, `secure-non-secure.html`, `domain.sub.html`) are in `Tests/Fixtures/wpt/cookies/`, with wptserve's host names written out, and run by `WPTCookieParsingTests` the way `cookies/resources/cookie-test.js` runs them. Cases built by code are ported as code: the four `prefix/__host.header*.html` and `prefix/__secure.header*.html` files by `WPTPrefixHeaderTests`, `size/name-and-value.html` with the two 4096-octet cases of `value.html` by `WPTCookieSizeTests`, and the control-character files `name/name-ctl.html`, `value/value-ctl.html`, and `attributes/attributes-ctl.sub.html` by `WPTControlCharacterTests`, the five `prefix/*document-cookie*.html` files by `WPTPrefixDocumentCookieTests`, `path/match.html` by `WPTPathMatchTests`, `value/value-overwrite.https.window.js` by `WPTValueOverwriteTests`, `attributes/httponly-overwrite.https.window.js` by `WPTHTTPOnlyOverwriteTests`, the two `path/*.https.window.js` files by `WPTPathAttributeTests`, the five `domain/` files by `WPTDomainAttributeTests`, the four `secure/set-from-{http,dom}` files and `samesite-none-secure/` by `WPTSecureTests`, `samesite/multiple-samesite-attributes.https.html` by `WPTSameSiteMultipleAttributesTests`, `prefix/__Http.https.html` and `__Host-Http.https.html` by `WPTPrefixHttpTests`, and `prefix/__host.explicit-path.https.window.js` and `set-and-delete-document-cookie.window.js` by `WPTDocumentCookieTests`. Their `document.cookie` cases run through the store as `CookieAPI.nonHTTP` in the test page or frame (`WPTPage`); nothing else of the DOM is involved. A file that runs a child window's tests (`fetch_tests_from_window`) is ported from the child page and counts the child's cases.

| Ported file | Passing | Total |
| --- | ---: | ---: |
| `cookies/name/name.html` | 45 | 45 |
| `cookies/value/value.html` | 26 | 26 |
| `cookies/attributes/invalid.html` | 26 | 26 |
| `cookies/attributes/max-age.html` | 10 | 10 |
| `cookies/attributes/path.html` | 21 | 21 |
| `cookies/size/name-and-value.html` | 11 | 11 |
| `cookies/prefix/__host.header.html` | 26 | 26 |
| `cookies/prefix/__host.header.https.html` | 20 | 20 |
| `cookies/prefix/__secure.header.html` | 16 | 16 |
| `cookies/prefix/__secure.header.https.html` | 16 | 16 |
| `cookies/name/name-ctl.html` | 65 | 66 |
| `cookies/value/value-ctl.html` | 65 | 66 |
| `cookies/attributes/attributes-ctl.sub.html` | 428 | 429 |
| `cookies/prefix/document-cookie.non-secure.html` | 35 | 35 |
| `cookies/prefix/__host.document-cookie.html` | 18 | 18 |
| `cookies/prefix/__host.document-cookie.https.html` | 14 | 14 |
| `cookies/prefix/__secure.document-cookie.html` | 12 | 12 |
| `cookies/prefix/__secure.document-cookie.https.html` | 12 | 12 |
| `cookies/path/match.html` | 16 | 16 |
| `cookies/value/value-overwrite.https.window.js` | 25 | 25 |
| `cookies/attributes/expires.html` | 23 | 23 |
| `cookies/attributes/path-redirect.html` | 18 | 18 |
| `cookies/attributes/domain.sub.html` | 53 | 54 |
| `cookies/attributes/secure.https.html` | 9 | 9 |
| `cookies/attributes/secure-non-secure.html` | 11 | 11 |
| `cookies/attributes/httponly-overwrite.https.window.js` | 8 | 8 |
| `cookies/size/attributes.www.sub.html` | 14 | 14 |
| `cookies/encoding/charset.html` | 6 | 6 |
| `cookies/ordering/ordering.sub.html` | 4 | 4 |
| `cookies/samesite/multiple-samesite-attributes.https.html` | 12 | 12 |
| `cookies/samesite-none-secure/cookies-without-samesite-must-be-secure.https.html` | 1 | 1 |
| `cookies/path/non-ascii-path-attribute.https.window.js` | 7 | 7 |
| `cookies/path/match-segment-boundaries.https.window.js` | 6 | 6 |
| `cookies/prefix/__host.explicit-path.https.window.js` | 5 | 5 |
| `cookies/prefix/__Http.https.html` | 7 | 7 |
| `cookies/prefix/__Host-Http.https.html` | 7 | 7 |
| `cookies/domain/` (four `.headers` files) | 12 | 12 |
| `cookies/domain/domain-attribute-idn-host.sub.https.html` | 6 | 6 |
| `cookies/secure/set-from-{http,dom}{,.https}.sub.html` | 8 | 8 |
| `cookies/set-and-delete-document-cookie.window.js` | 1 | 1 |

The `value.html` row counts its 26 transcribed cases; its two size cases pass in `WPTCookieSizeTests`. A `Set-Cookie` value a test server sends is first read the way `Fetch`'s HTTP/1.1 parser reads it (`SetCookieField`): a bare LF ends the field line, and CR and NUL become spaces. That is why "Set cookie but ignore value after LF" passes: the store sees `test=13`, not the whole string, which draft 22 5.6 step 1 would ignore.

The control-character files expect three things draft 22 and `Fetch` do otherwise, kept as expected failures:

- "Cookie with %xa in name is rejected or modified (HTTP).", in both `name-ctl.html` and `value-ctl.html`: the server sends `Set-Cookie: test10` LF `name=10`. The test accepts a failed fetch or `test10 name=10`; `Fetch` takes the bare LF as the end of the line (RFC 9112 2.2) and ignores `name=10`, a line with no colon, so the store gets `test10`, a cookie with an empty name (draft 22 5.6 step 3).
- "Cookie with %x9 after Secure attribute is handled correctly." expects `Secure` followed by a tab to set the cookie from an `http` page. Draft 22 5.6 trims the tab, so the attribute is `Secure`, and 5.7 step 13 ignores a secure cookie set from a non-secure page.

One more expected failure is draft 22 against a newer draft: `domain.sub.html`, "No cookie returned for domain with single dot ('.') value.". Draft 22 5.6.3 strips the leading dot of `Domain=.`, leaving an empty domain, which 5.7 makes a host-only cookie, so it is set.

Ported results are reported as the "wpt cookies" row, each file against its upstream total counted by `WPTSubtests` (the size cases of `value.html` are left out of that file's count and reported on their own), and `WPTNotRunYetTests` reports every other test file in `cookies/` as not run yet, so the row measures the whole directory. Not ported: the rest of the `samesite/`, `schemeful-same-site/`, `partitioned-cookies/`, and `third-party-cookies/` folders (they test how a browser computes a request's same-site status, which the caller supplies here), and the other `document.cookie` tests (they need frames, navigation, or a DOM).

`COOKIES_UPDATE_EXPECTED_FAILURES=1 script/test` rewrites the lists; check that the diff only removes lines. Results are written for the repo's conformance report as "http-state parser", "http-state dates", "publicsuffix-list", "wpt cookies", "wpt cookiestore", and "wpt storage-access-api", under the area "Networking".

The `cookiestore` and `storage-access-api` directories are counted, not run: `WPTCookieStoreNotRunYetTests` and `WPTStorageAccessNotRunYetTests` report every test file in them as not run yet, each against its subtests counted by `WPTSubtests`.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **`cookiestore` and `storage-access-api` are counted here, each as its own row** (issue 927). The Cookie Store API is a script interface over this store, and the Storage Access API decides when a third-party context gets its cookies, so both land on this package when they are built. Rejected: folding them into "wpt cookies", which would make that row a mix of three specs.

- **The name prefixes follow draft-ietf-httpbis-layered-cookies, the rest stays on draft 22** (issue 1025). `__Http-` needs `Secure` and `HttpOnly`, so `document.cookie` can never set it. `__Host-Http-` needs that and the `__Host-` rules. A nameless cookie's value may not start with `__Http-`. `__Host-` needs a `Path` attribute whose own value is "/": draft 22 turns `Path=` and a bare `Path` into the default path, so from a page at `/` they used to pass. These are the prefix rules browsers ship and that newer web-platform-tests check, and each is a few lines in the storage model. Rejected: moving everything to layered-cookies now. That draft restructures parsing (paths as segments, a non-ASCII `Path` fails the cookie, an empty `Path` keeps an earlier one) and is still changing, with no numbered revision on 2026-12-12. Re-read it when it settles.

- **`expires.html` and `domain.sub.html` are ported after all** (issue 1024), reversing the earlier choice to leave them out because they depend on the date and on the server's host names. A fixed clock (`ManualClock`, 2023-11-14) stands in for "now", and wptserve's host names are written out. The fixed clock also keeps `expires.html`'s 2027 date in the future, which the live suite will not. The case arrays were evaluated once from the upstream files with a JavaScript engine to make the fixtures; nothing runs JavaScript at test time. `multiple-samesite-attributes.https.html` is ported with the `Set-Cookie` values wptserve really sends, which have one `SameSite` each (a Python dict keeps one of two equal keys), not the two its script's docstring lists.

- **The "wpt cookies" row is the whole `cookies/` directory** (issue 576). Ported files report against their counted upstream totals; every other test file is reported as not run yet with its subtests counted through the test-only dependency on `WPTSubtests`, so the row cannot read as done while most of the directory (which needs a DOM, frames, or a server) is not run. A count that is only a lower bound is used as it is, as the other packages do: it can only make the row look less done than it is. Rejected: keeping ported results off the report as extracts, which hid 218 passing cases.
- The persistent store is the system SQLite through the SDK's `SQLite3` module, following `BrowserData`'s choice and its reasons (no third-party code, ships with macOS and iOS, one file, numbered `user_version` migrations, a newer database refused). One table keyed by name, domain, host-only flag, and path (`WITHOUT ROWID`), indexed by domain (retrieval looks up a host and its parent domains) and by expiry-time (expired cookies are removed by range). WAL journaling; every call is one transaction.
- `BrowserData`'s SQLite wrapper (`SQLiteConnection`, `SQLiteValue`, `SQLiteRow`, `SQLiteError`) is copied, trimmed to text, integer, and real columns, not shared. It is internal to `BrowserData`, so sharing means changing that package's contract in a separate PR, and depending on `BrowserData` would tie the network stack to the browser's history and bookmarks package. The copy is about 200 lines that rarely change. Rejected: making `BrowserData`'s wrapper public (another package's contract), and a new shared `SQLite` package now (a separate task; worth doing when Storage, P4, needs SQLite too, at which point both copies should move into it).
- The store-specific tests run against both stores (`StoreKind`): `StoreKindTests` covers each table operation through the public API, and the whole http-state parser corpus runs on both and must give the same results. The algorithm tests run on the in-memory store only, since the algorithms are the same code for both.

- The algorithms are written once, in `CookieJar`, against an internal synchronous protocol, `CookieTable`. Each store is an actor that owns a table and calls the jar without suspending, so a `Set-Cookie` is checked against the store and applied in one step even when requests run concurrently; the SQLite table also wraps each call in a transaction. Rejected: an actor running the algorithms over an `async` store protocol (each `await` lets another call in between reading and writing, the reentrancy race), and putting the algorithms in each store (two copies to keep in step).
- Creation-times are made unique: a new cookie created no later than the latest one the store has seen gets that time plus a microsecond, as Chrome's cookie store does. The retrieval order (5.8.3 step 4) sorts by creation-time, and a response that sets several cookies sets them in one instant (always, under a test clock); without this their order would be arbitrary. A replaced cookie keeps its old creation-time (5.7 step 23).
- "Remove excess cookies" runs after every stored cookie, with limits of 180 cookies per domain and 3000 in all (`CookieStoreLimits`, Chrome's and Firefox's per-domain number; the draft gives 50 and 3000 as examples). It removes exactly the excess, in the draft's priority order, oldest last-access-time first, ties broken by creation-time. Rejected: Chrome's purge down to a lower mark (an optimization, not behavior the draft asks for).
- Expired cookies are removed at the start of every operation, which is how "evict all expired cookies if at any time an expired cookie exists" (5.7) is met without a timer.
- A "secure" connection (5.7 step 13, 5.8.3) is an `https` or `wss` URL, or a loopback host (`localhost`, `*.localhost`, `127.0.0.0/8`, `[::1]`), as Secure Contexts' "potentially trustworthy" treats them and as the draft's note suggests.
- An IP address is a canonicalized host (5.1.2) as the URL serializes it, IPv6 in brackets. The draft's canonicalization accepts only domain labels, which would leave cookies unusable on IP hosts; browsers keep cookies on them host-only. Domain matching (5.1.3) still refuses to match a subdomain against an IP address.
- The request's same-site status, its API (HTTP or non-HTTP), its method, and whether it is a top-level navigation are given by the caller in `CookieRequest`. Computing "site for cookies" (5.2) needs documents, navigables, and workers, which this package does not have. "The target browsing context ... is the active browsing context or a top-level traversable" in 5.8.3 is read as "the request is a top-level navigation".

- The Public Suffix List is Mozilla's `public_suffix_list.dat`, committed unchanged in `Sources/Cookies/Resources/` and read once, lazily, through `Bundle.module` (`PublicSuffixList.bundled`). `script/update-public-suffix-list` (Ruby) copies it from a pinned commit of [publicsuffix/list](https://github.com/publicsuffix/list), checking that its section markers are there; to update, change `COMMIT` in that script and the matching commit in `script/bootstrap`, run it, run `script/cibuild`, and commit both. Rules in Unicode are converted to ASCII through `WebURL`'s host parser when the list is read, so they compare with hosts as URLs hold them; doing it at load (a few hundred rules) keeps the committed file byte-identical to upstream and needs no Punycode in Ruby. The ICANN and private sections are both used, as browsers do for cookies. The file is MPL 2.0 and keeps its license header; it is data read at run time, unmodified. Rejected: generating Swift source from the list (16,000 lines, against the 400-line file limit, and a diff nobody can review), fetching the list at run time (a network dependency at launch and in tests), and Apple API (there is no public one).
- The list's own `tests/tests.txt` is fetched by `script/bootstrap` at the same commit and run under the ratchet. Its inputs are domain names as typed, so the test turns each into a URL's host first; `null` and a leading dot, which no host has, count as having no registrable domain.

- `Partitioned` is not parsed. Revision 22 of the draft does not define it (it mentions partitioning only as something some user agents do, in 7.1); it lives in the separate CHIPS draft. An unknown attribute is ignored (5.6 step 7), which is what this package does with it until partitioning is taken on.
- Cookie text is bytes, and the public API carries it as `String`s whose code points are the bytes (U+0000 to U+00FF), the same isomorphic form `Fetch` uses for header values. Every length in the draft is in octets, every comparison is bytewise, and a `Cookie` header must give back exactly the bytes a server sent, including bytes that are not UTF-8. A `Set-Cookie` string holding a code point above U+00FF is not a byte string and is ignored. Callers with UTF-8 text (`document.cookie`) encode it to UTF-8 and isomorphic-decode it first, as HTML says. Rejected: `[UInt8]` in the API (every caller converting), and UTF-8 `String`s (lossy for non-UTF-8 bytes, and the octet counts would need re-encoding).
- The lifetime limit is the recommended 400 days (5.5), applied to `Expires` and `Max-Age` as they are parsed. A non-positive `Max-Age` and anything "earliest representable" is `Date.distantPast`; a session cookie's expiry-time is `Date.distantFuture`.

- The spec is draft-ietf-httpbis-rfc6265bis-22, the latest revision on the IETF datatracker on 2026-12-03, which has not yet been published as an RFC. Moving to a later revision or the RFC means re-reading sections 5.1 to 5.8 against the code, which cites them.
- Dates are computed with integer civil-date arithmetic in UTC (`CivilDate`), not `Calendar`: the algorithm needs exact rejection of days a month does not have and years before 1601, and integer arithmetic has no locale or time zone to get wrong.
