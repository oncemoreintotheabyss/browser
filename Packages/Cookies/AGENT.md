# Cookies

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

HTTP cookies as the current cookie draft defines them: [draft-ietf-httpbis-rfc6265bis-22](https://datatracker.ietf.org/doc/draft-ietf-httpbis-rfc6265bis/22/) (December 2025), the revision that obsoletes RFC 6265.
Section numbers in this package refer to that revision.
This is component P3 in `project/PLAN.md`.

In scope: parsing a `Set-Cookie` header (5.6) with its dates (5.1.1), the storage model (5.7), and the retrieval algorithm that builds the `Cookie` header (5.8).
Also the algorithms of the [Cookie Store API](https://cookiestore.spec.whatwg.org/), which scripts reach through a script engine's binding.
The cookie name prefixes follow [draft-ietf-httpbis-layered-cookies](https://httpwg.org/http-extensions/draft-ietf-httpbis-layered-cookies.html) instead (see Decisions).

Not in scope: deciding a request's same-site status from documents and workers (5.2; the caller knows its documents), `document.cookie` itself (HTML), cookie partitioning (CHIPS), and the user's cookie policy.

## Contract

Exposed, all `Sendable`:

- `CookieStore`, the protocol every store implements; every method is `async throws`.
  `receive(setCookie:for:) -> Cookie?` parses one `Set-Cookie` value (5.6) and runs the storage model (5.7), returning the stored cookie, or nil when ignored.
  `cookieString(for:) -> String` is the `Cookie` header value for a request (5.8.3), empty when no cookie applies, and updates last-access-times.
  `cookieList(for:) -> [Cookie]` is the same retrieval's cookie-list (5.8.3 steps 1 to 4), in its order.
  `set(_: CookieInit, for:) -> Bool` is the Cookie Store API's "set a cookie" (false for its failure), which `ScriptCookieStore` calls.
  Also `cookies() -> [Cookie]`, `endSession()` (drop session cookies: "the current session is over"), and `removeAll()`.
- `SynchronousCookieStore`, a `CookieStore` that also answers without suspending, for `document.cookie` (#3775): `receiveSynchronously(setCookie:for:)` and `cookieStringSynchronously(for:)`, with a `.nonHTTP` request, atomic against the store's other calls from any thread.
  Both stores are one.
- `StoredDocumentCookies(store:)`, in a product of its own, `DocumentCookies`: `ScriptEngineInterface`'s `DocumentCookieAccess` over a `SynchronousCookieStore`, UTF-8 encoding what a script writes and decoding what it reads.
  It is apart so that `Cookies` does not depend on the script engine's interface.
- `ObservableCookieStore`, a `CookieStore` whose `changes()` hands out a stream of `[CookieChange]` batches, one per call that changes cookies (#1639): each `CookieChange` is a `Cookie` and `.changed` or `.deleted`, as the Cookie Store API counts them.
  Its `observeChanges(_:)` tells a function each batch before the call that made it returns, for a caller that must know the change was told (#3944).
  Both stores are one.
- `ScriptCookieStore(store:url:baseURL:sameSiteStatus:)`: the [Cookie Store API](https://cookiestore.spec.whatwg.org/) for one global (its creation URL and API base URL), the method steps after argument conversion and the algorithms behind them.
  `get(name:)`, `get(_: CookieStoreGetOptions)`, `getAll(_:)`, `set(_: CookieInit)`, and `delete(_: CookieStoreDeleteOptions)` throw `ScriptCookieError.securityError` for an opaque origin and `.typeError(_:)` where the method rejects with a `TypeError`.
  Its names and values are scalar value strings (`CookieInit`, `CookieListItem`), UTF-8 encoded into the store and decoded out of it.
  `changeLists(for:)` is "process cookie changes" for the global: the changes its creation URL observes as a `CookieChangeLists` (changed items, deleted names), or nil when no `change` event fires.
  Firing the event is the engine's (#3810, #3811); service worker subscriptions are not here yet.
- `InMemoryCookieStore(clock:publicSuffixList:limits:)`, an actor, for private browsing and other packages' tests.
- `SQLiteCookieStore(url:clock:publicSuffixList:limits:)`, an actor over one SQLite database file, the persistent store; it throws `SQLiteError` when the file cannot be opened or comes from a newer schema.
  It keeps session cookies until `endSession()`, which the app calls when it decides the session is over (at launch, unless it restores the last session).
- `CookieRequest(url:sameSiteStatus:api:method:isTopLevelNavigation:)`: the request a cookie arrives with or is retrieved for.
  `api` is `CookieAPI.http` (default) or `.nonHTTP` (`document.cookie`); `method` defaults to `GET`.
- `SameSiteStatus` (`.sameSite`, `.crossSite`), with `init(url:siteForCookies:publicSuffixList:)` for 5.2 step 2 (nil site for cookies: no client, same-site).
- `Site(_ origin:publicSuffixList:)`: HTML's "obtain a site" for a tuple origin (scheme and registrable domain).
- `Cookie`: the stored fields of 5.7 (`name`, `value`, `expiryTime`, `domain`, `path`, `creationTime`, `lastAccessTime`, `isPersistent`, `isHostOnly`, `isSecureOnly`, `isHTTPOnly`, `sameSite`).
  `SameSite`: `.default`, `.lax`, `.none`, `.strict`.
- `CookieClock` (`now()`) and `SystemCookieClock`; `CookieStoreLimits(cookiesPerDomain:cookies:)`.
- `PublicSuffixList`: `bundled`, `init(_ text:)`, `publicSuffix(of:)`, `isPublicSuffix(_:)`, `registrableDomain(of:)`, over ASCII hosts as `WebURL` holds them.

Cookie names, values, paths, and `Set-Cookie` and `Cookie` header values are byte strings carried as `String`s whose code points are the bytes, the isomorphic form `Fetch` uses for header values.

Consumed: `WebURL` (URLs, hosts, origins, and its IDNA for the list's Unicode rules) and `Infra` (byte-lowercase, byte-case-insensitive match, isomorphic string, isomorphic decode and encode, and ASCII decode).
Foundation and the SDK's `SQLite3` module from the system.

### For Fetch

In HTTP-network-or-cache fetch, when credentials are included, before sending: `let value = try await store.cookieString(for: request)` and, if `value` is not empty, append (`Cookie`, `value`) to the request's header list.
After the response arrives (not for a 1xx), for each `Set-Cookie` value separately (never combined): `try await store.receive(setCookie: value, for: request)`.
The `CookieRequest` for both is the request's current URL, `SameSiteStatus(url: currentURL, siteForCookies: client's site for cookies, or nil when there is no client)`, `api: .http`, the current method, and `isTopLevelNavigation` true for a navigation request of a top-level traversable.
A request redirected through another site is `.crossSite` whatever its current URL (Fetch's redirect-taint).
Each redirect hop is a new request: store that hop's `Set-Cookie`s against that hop's URL before following it.

## Conformance

Run `script/bootstrap` once, then `script/test`.
The tests are two targets: `CookiesTests` holds the unit tests, and `CookiesConformanceTests` the ratchets (http-state, the public suffix list's tests, and the web-platform-tests files), with everything only they need (ConformanceRunner, JavaScriptCoreEngine, WPTTestharness, WPTSubtests, and the rest).
`swift test --filter CookiesTests` is the fast loop; `script/test` runs both.
What both use (`ManualClock`, `TemporaryDirectory`, `StoreKind`) is the `CookiesTestSupport` target in `Tests/CookiesTestSupport/`, which each imports `@testable`.
Suites, pinned in `script/bootstrap`:

- [http-state](https://github.com/abarth/http-state) at `155e45c6168e6de2eb727193010fd12e3c789185`, its last commit (2017; the repository is still at that address and not archived).
  It has no license file; its README says every contribution is an IETF Contribution under the IETF's Note Well.
  It is fetched at test time and never committed.
- [publicsuffix/list](https://github.com/publicsuffix/list) `tests/`, at the commit of the bundled list.

They run http-state `tests/data/parser`, `tests/data/dates/examples.json`, and `tests/data/dates/bsd-examples.json`, and publicsuffix-list `tests/tests.txt`.
How many pass is on the conformance site: [http-state parser](https://oncemoreintotheabyss.github.io/browser/spec/networking/http-state-parser/), [http-state dates](https://oncemoreintotheabyss.github.io/browser/spec/networking/http-state-dates/), and [publicsuffix-list](https://oncemoreintotheabyss.github.io/browser/spec/networking/publicsuffix-list/).

The parser tests run as the suite's own server runs them (`HTTPStateParserTests` says how), with a clock fixed at the pinned commit's date, through `HTTPStateParserCorpus`, a ConformanceRunner adapter.
Where the corpus expects RFC 6265 and draft 22 says otherwise, the case is an upstream erratum in `Tests/UpstreamErrata/http-state/tests/data/parser.json`, whose correction is the `-expected` file as draft 22 has it.
There is no upstream issue to link: http-state has had no commit since 2017.
The errata:

- A name-value pair without `=`, or with an empty name (`foo`, `=x`, `=a=bar`, `"foo;bar"=baz`): RFC 6265 5.2 ignored the cookie; draft 22 5.6 step 3 makes it a cookie with an empty name, sent as its value alone (5.8.3 step 6), and two such cookies replace each other. 0004, 0021, 0023 to 0028, chromium0009, chromium0010, chromium0012, mozilla0012, mozilla0014 to mozilla0017, name0017, name0023, name0025, name0028, name0031 to name0033.
- A control character in the value (`AAA=BB` then NUL or CR): the corpus expects the value cut at it; draft 22 5.6 step 1 ignores the whole string. disabled-chromium0022, disabled-chromium0023.
- An empty `Domain` after a real one (`domain=foo.example.org; domain=`): RFC 6265 5.2.3 ignored an empty `Domain`; draft 22 5.6.3 keeps it, so the last `Domain` is empty and the cookie is host-only. optional-domain0042.
- A percent-encoded request path (`/cookie-parser-result/f%6Fo/bar` against `Path=/cookie-parser-result/foo/bar`): the corpus expects decoding; draft 22 5.6 says not to decode and 5.1.4 compares octets. disabled-path0029.

web-platform-tests `cookies/` is driven by scripts and a server, so its data-shaped cases are ported, from WPT commit `81d7e265a21b36ca4e752e6359d2024d8fffba78` (the repo's pin).
The case arrays of the files that call `httpCookieTest`, `httpRedirectCookieTest`, and `domCookieTest` (`name/name.html`, `value/value.html`, `encoding/charset.html`, `size/attributes.www.sub.html`, `ordering/ordering.sub.html`, and the `attributes/` files `invalid.html`, `max-age.html`, `path.html`, `path-redirect.html`, `expires.html`, `secure.https.html`, `secure-non-secure.html`, `domain.sub.html`) are in `Tests/Fixtures/wpt/cookies/`, with wptserve's host names written out, and run by `WPTCookieParsingTests` the way `cookies/resources/cookie-test.js` runs them.
Cases built by code are ported as code: the four `prefix/__host.header*.html` and `prefix/__secure.header*.html` files by `WPTPrefixHeaderTests`, `size/name-and-value.html` with the two 4096-octet cases of `value.html` by `WPTCookieSizeTests`, and the control-character files `name/name-ctl.html`, `value/value-ctl.html`, and `attributes/attributes-ctl.sub.html` by `WPTControlCharacterTests`, the five `prefix/*document-cookie*.html` files by `WPTPrefixDocumentCookieTests`, `path/match.html` by `WPTPathMatchTests`, `value/value-overwrite.https.window.js` by `WPTValueOverwriteTests`, `attributes/httponly-overwrite.https.window.js` by `WPTHTTPOnlyOverwriteTests`, the two `path/*.https.window.js` files by `WPTPathAttributeTests`, the five `domain/` files by `WPTDomainAttributeTests`, the four `secure/set-from-{http,dom}` files and `samesite-none-secure/` by `WPTSecureTests`, `samesite/multiple-samesite-attributes.https.html` by `WPTSameSiteMultipleAttributesTests`, `prefix/__Http.https.html` and `__Host-Http.https.html` by `WPTPrefixHttpTests`, and `prefix/__host.explicit-path.https.window.js` and `set-and-delete-document-cookie.window.js` by `WPTDocumentCookieTests`.
Their `document.cookie` cases run through the store as `CookieAPI.nonHTTP` in the test page or frame (`WPTPage`); nothing else of the DOM is involved.
A file that runs a child window's tests (`fetch_tests_from_window`) is ported from the child page and counts the child's cases.

Also ported: `path/non-ascii-path-attribute.https.window.js`, `path/match-segment-boundaries.https.window.js`, `path/match-percent-encoded.https.window.js` (by `WPTPathPercentEncodedTests`, without its service worker, which only synthesizes the probed document, so its last subtest, unregistering that worker, is not ported), `path/default.html` (by `WPTPathDefaultTests`, its testdriver `delete_all_cookies` being the store's `removeAll()`), the four `.headers` files of `domain/`, and `domain/domain-attribute-idn-host.sub.https.html`.
How many pass, file by file, is on [the conformance site's "wpt cookies" page](https://oncemoreintotheabyss.github.io/browser/spec/networking/wpt-cookies/).

The `value.html` result counts its transcribed cases; its two size cases pass in `WPTCookieSizeTests`.
A `Set-Cookie` value a test server sends is first read the way `Fetch`'s HTTP/1.1 parser reads it (`SetCookieField`): a bare LF ends the field line, and CR and NUL become spaces.
That is why "Set cookie but ignore value after LF" passes: the store sees `test=13`, not the whole string, which draft 22 5.6 step 1 would ignore.

The control-character files expect three things draft 22 and `Fetch` do otherwise, and no shipping engine does either, so they are upstream errata in `Tests/UpstreamErrata/wpt/cookies/`, each corrected to what `document.cookie` should read (`WPTControlCharacterTests` checks them; the upstream report is drafted in #3513):

- "Cookie with %xa in name is rejected or modified (HTTP).", in both `name-ctl.html` and `value-ctl.html`: the server sends `Set-Cookie: test10` LF `name=10`.
  The test accepts a failed fetch or `test10 name=10`; `Fetch` takes the bare LF as the end of the line (RFC 9112 2.2) and ignores `name=10`, a line with no colon, so the store gets `test10`, a cookie with an empty name (draft 22 5.6 step 3), corrected to `test10`.
- "Cookie with %x9 after Secure attribute is handled correctly." expects `Secure` followed by a tab to set the cookie from an `http` page.
  Draft 22 5.6 trims the tab, so the attribute is `Secure`, and 5.7 step 13 ignores a secure cookie set from a non-secure page, corrected to no cookie.

One more expected failure is draft 22 against a newer draft: `domain.sub.html`, "No cookie returned for domain with single dot ('.') value.".
Draft 22 5.6.3 strips the leading dot of `Domain=.`, leaving an empty domain, which 5.7 makes a host-only cookie, so it is set.

Ported results are reported as the "wpt cookies" row, each file against its upstream total counted by `WPTSubtests` (the size cases of `value.html` are left out of that file's count and reported on their own), and `WPTNotRunYetTests` reports every other test file in `cookies/` as not run yet, so the row measures the whole directory.
Subtests are counted from scripts read only from the folders `script/bootstrap` fetches (`WPTNotRunYetTests.fetchedFolders`); a file whose helper lies outside them counts as a lower bound.
The `samesite/` pages that need a server run in Fetch, which reports them in the same row (`WPTNotRunYetTests.filesRunElsewhere`).
The two `samesite/get_*-default-samesite.html` pages, which only need testdriver's cookie commands, run whole here (`WPTTestDriverCookieTests`, #4175), with the same store and driver as the `cookiestore` files below.
Not ported: the `schemeful-same-site/`, `partitioned-cookies/`, and `third-party-cookies/` folders (they test how a browser computes a request's same-site status, which the caller supplies here), and the other `document.cookie` tests (they need frames, navigation, or a DOM).

The ratchet runs on ConformanceRunner (`Support/Ratchet.swift`, whose `Ratchet` and `Outcome` shadow ConformanceRunner's in this target; a file's tests not run are skipped as `not ported N` up to its upstream total).
`CONFORMANCE_RATCHET=tighten script/test` drops the cases that pass, and `CONFORMANCE_RATCHET=record` rewrites the lists; check that the diff only removes lines.
Results are written for the repo's conformance report as "http-state parser", "http-state dates", "publicsuffix-list", "wpt cookies", "wpt cookiestore", and "wpt storage-access-api", under the area "Networking".

`WPTCookieStoreTests` runs the `cookiestore` files whose globals include the window, the pages among them, whole, through `WPTTestharness` in JavaScriptCore at wptserve's HTTPS origin.
The page's `cookieStore` is `ScriptCookieStore` over a fresh `InMemoryCookieStore` (`PageCookieStore`), and its `fetch()` to `cookie_helper.py` is answered against the same store (`CookieHelperServer`, standing in for wptserve), which serves its frames' and popups' documents, and any other file it asks for, from the folders `script/bootstrap` fetches (`CheckoutFetcher`).
A frame shares its page's `cookieStore`, with the page's URL, until each document can have its own (#3753).
A page that imports a child window's subtests (`fetch_tests_from_window`) reports them too; upstream's count leaves them out (#3752), so they are not checked.
Subtests only a service worker registers are skipped; the failures left need `history`, fragment navigation, service workers, `element.style`, or a frame's own origin.
Its `document.cookie` reads and writes the same store at once, through `SynchronousCookieStore` (`StoredDocumentCookies`).
Its `test_driver` cookie commands are answered from the same store (`StoreTestDriver`): every cookie a same-site HTTP request to the page's URL would carry, HttpOnly ones too, with each cookie's domain as stored and a `Default` same-site flag reported as `Lax`, which is how the store holds it.
`WPTCookieStoreNotRunYetTests` reports the other `cookiestore` files as skipped, and `WPTStorageAccessNotRunYetTests` every `storage-access-api` file, a case per subtest counted by `WPTSubtests`.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
