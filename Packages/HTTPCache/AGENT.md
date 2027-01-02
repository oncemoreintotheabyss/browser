# HTTPCache

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

A private HTTP cache, [RFC 9111](https://www.rfc-editor.org/rfc/rfc9111), plugged into Fetch as its `HTTPCachePartition`: what may be stored (section 3), freshening with a 304 (3.2 and 4.3.4), matching a request with `Vary` (4.1), and validating a stored variant that does not match by its entity tag (4.3.1), freshness lifetimes and ages (4.2), when a stored response must be validated (4.2, 5.2), `Age` on what it serves (5.1), invalidation after an unsafe method (4.4), freshening with a 200 to `HEAD` (4.3.5), storing 206 responses, answering single ranges from stored responses, and completing a stored part by asking only for the rest (3.4), `stale-if-error` for a 5xx (RFC 5861 section 4), serving stale when a validation gets no response (RFC 9111 section 4.2.4), and marking a stored response that may be served while it is revalidated (`stale-while-revalidate`, RFC 5861 section 3), which Fetch then serves and validates in the background; and `No-Vary-Search` (a draft), reusing a response for a URL that differs only in the query parameters it names.
Entries are kept per network partition key and live in memory or on disk, within a size limit.

Not here: the cache modes, conditional request headers, and when to look in the cache, which are the Fetch standard's and live in `Fetch`; shared-cache rules (`s-maxage`, `proxy-revalidate`, `Authorization`), since a browser's cache is private; combining parts other than a start and its rest.

## Contract

Exposed, all `Sendable`:

- `PrivateCache`: `init(store:clock:maximumBodySize:)`, an `HTTPCachePartition` (`Fetch`).
  Give it to `Fetcher(httpCache:)`.
- `CacheStore`: `entries(for:)`, `put(_:replacing:)`, `removeAll(for:)`.
  `MemoryCacheStore(capacity:)` drops the entries stored longest ago past its capacity; `DiskCacheStore(folder:capacity:)` keeps one binary property list per primary key, named by its SHA-256, and past `capacity` (256 MiB by default) removes the files stored longest ago; `size`.
- `CacheEntry` (`Codable`): `id`, `primaryKey`, `selectingHeaders`, `status`, `statusMessage`, `headers`, `body`, `requestTime`, `responseTime`, `url` (only for a response with `No-Vary-Search`); `CacheEntry.Field`.
- `CacheClock` (`now()`) and `SystemCacheClock`.

Consumed: `Fetch` (`HTTPCachePartition`, `StoredResponse`, `Request`, `Response`, `HeaderList`), `WebURL` (resolving `Location` and `Content-Location`, origins), `WebSecurity` (structured fields, for `No-Vary-Search`), `FormEncoding` (`URLSearchParams`, for comparing queries).
Foundation and CryptoKit from the system.

## Conformance

[http-tests/cache-tests](https://github.com/http-tests/cache-tests) (BSD-3-Clause, Mark Nottingham) at `3942fbfe1f6d23406e55b4120cde61da98080539`, the tests a browser's cache runs (not `browser_skip`, not `cdn_only`).
`script/test` runs them from the committed export; `script/bootstrap` fetches the suite only for the report's commit.

`CacheTestsConformanceTests` runs each test the way the suite's browser runner does: `CacheTestRun` ports `test-engine/client/test.mjs` (requests, `checkResponse`, the body check, `checkServerRequests`), and `CacheTestServer` runs upstream's own `test-engine/server/handle-test.mjs` in JavaScriptCore as a network under `Fetcher`, with `PrivateCache` in Fetch's default cache mode, each request with a client (the test page, as in the browser runner, so stale-while-revalidate responses are served), a yield after each response so a background revalidation finishes, and a `TestClock` that a pause moves by three seconds.
The server's modules are committed as one plain script, `Tests/Fixtures/cache-tests/server.js`, made by `script/export-cache-tests`, which is rerun when the suite's pin moves and stops at an import or export form it does not know.
The few parts of Node the server uses are ours, in `Tests/Fixtures/cache-tests-node/node-parts.js`, with the test clock as its time: a pause moves the clock.
Failure messages are upstream's; `CONFORMANCE_VERBOSE=1 script/test` prints them.

Every suite file runs.
How many pass is on [the conformance site's cache-tests page](https://oncemoreintotheabyss.github.io/browser/spec/networking/cache-tests/).

The ratchet is ConformanceRunner's: `Tests/ExpectedFailures/cache-tests/<suite id>.txt` lists the test ids expected to fail.
`CONFORMANCE_RATCHET=tighten script/test` drops the ones that now pass; ConformanceRunner's `AGENT.md` has the other switches.
`Tests/UpstreamErrata/cache-tests/<suite id>.json` holds the tests upstream has wrong, each with its evidence and, where the format can say it, the test as it should read, which runs in its place.
They are: serving stale on a disconnect when `must-revalidate` or `no-cache` forbids it (upstream wants a 504, which only a proxy can give; a browser's fetch rejects, which the format cannot expect, so these two do not run); `Set-Cookie` in a cached response (Fetch's filtered response hides it; `StoredFieldsTests` checks it is stored); a `Warning` header on a stale response (RFC 9111 obsoletes it); serving stale on a 503; a partial response whose `Content-Range` disagrees with its body; freshening with a 410 to `HEAD`; the later of two `max-age` directives, or a decimal or malformed one, used; an `Age` with a parameter read as a number; a heuristic lifetime longer than a tenth of the time since `Last-Modified`; `Age` on a response from the server; and quotes added to an unquoted entity-tag.

web-platform-tests' `fetch/http-cache/*.any.js` (BSD-3-Clause) at `81d7e265a21b36ca4e752e6359d2024d8fffba78`, Fetch's pin, the 12 files that need no frames, popups, or authentication; they report in Fetch's "wpt fetch" row.
`script/bootstrap` fetches the suite's `fetch` folder for the report's commit; the tests read `Tests/Fixtures/wpt-http-cache/`, each file's tests as its `run_tests()` call receives them, exported by `script/export-wpt-http-cache` (macOS's `jsc` shell, by hand).
`WPTHTTPCacheTests` runs them as a browser page would: `WPTHTTPCacheRun` ports `http-cache.js` (templates, `fetch()` from the page in "cors" mode, `checkResponse`, the body check, `checkRequests`), and `WPTHTTPCacheServer` ports `resources/http-cache.py` as a fake network, its data given rather than sent in `Test-Requests`.
The ratchet's lists are `Tests/ExpectedFailures/wpt/fetch/http-cache/<file>.txt`, by subtest name, and its errata `Tests/UpstreamErrata/wpt/fetch/http-cache/<file>.json`.

The files: `304-update`, `cache-mode`, `cc-request`, `credentials.tentative`, `freshness`, `heuristic`, `invalidate`, `no-vary-search.tentative`, `partial`, `post-patch`, `status`, and `vary`.
How many pass is on [the conformance site's "wpt fetch" page](https://oncemoreintotheabyss.github.io/browser/spec/networking/wpt-fetch/).

The errata: the 206 tests whose `Content-Range` disagrees with the body (as in cache-tests); and `post-patch`, whose second request expects the server's default body from a response it expects from the cache, which holds the first body.

The same export holds `fetch/api/request/request-cache-*.any.js`, in `Tests/Fixtures/wpt-request-cache/`, with `now` the test clock's start.
`WPTRequestCacheTests` runs each test twice, with an `ETag` and with a `Last-Modified`, as upstream does: `WPTRequestCacheRun` ports `request-cache.js`'s `make_test` (one URL fetched once per cache mode, then what the server saw, from its `querystate`), against wptserve's own `resources/cache.py`, which `script/test` starts beside the tests; a cross-origin redirect goes to its `www1` subdomain.
It replaced a Swift port of `cache.py` (#1368), with the same outcomes: every test passed both ways.
Lists are `Tests/ExpectedFailures/wpt/fetch/api/request/<file>.txt`.

The files: `request-cache-default-conditional`, `-default`, `-force-cache`, `-no-cache`, `-no-store`, `-only-if-cached`, and `-reload`.

`fetch/api/basic/conditional-get.any.js` is ported by hand (`WPTConditionalGetTests`) and run against wptserve's own `fetch/api/resources/cache.py`, which `script/test` starts beside the tests (`../../script/wpt-server`); `WPTServer` reaches it through Fetch's test-only `TestServerAccess` (`@testable import Fetch`).
An `ETag`-only response is revalidated, the 304's header surfacing on the stored 200.
It reports in Fetch's "wpt fetch" row too, and Fetch lists it as run elsewhere.
Rejected: a Swift port of `cache.py`, as #1368 freezes new stand-ins for the server.

Upstream's server-state check never fails for an expected header the server did not see (its last loop tests headers it has just deleted), so the port lets that pass too, and `force-cache` with `Vary: *` passes without the validators it expects.

`PrivateCacheTests` covers what the suites do not: streamed bodies, the disk store, `Age`.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
