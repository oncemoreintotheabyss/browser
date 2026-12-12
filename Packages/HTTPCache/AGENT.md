# HTTPCache

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

A private HTTP cache, [RFC 9111](https://www.rfc-editor.org/rfc/rfc9111), plugged into Fetch as its `HTTPCachePartition`: what may be stored (section 3), freshening with a 304 (3.2 and 4.3.4), matching a request with `Vary` (4.1), freshness lifetimes and ages (4.2), when a stored response must be validated (4.2, 5.2, 5.4), `Age` on what it serves (5.1), invalidation after an unsafe method (4.4), freshening with a 200 to `HEAD` (4.3.5), storing 206 responses, answering single ranges from stored responses, and completing a stored part by asking only for the rest (3.4), `stale-if-error` for a 5xx (RFC 5861 section 4), serving stale when a validation gets no response (RFC 9111 section 4.2.4), and marking a stored response that may be served while it is revalidated (`stale-while-revalidate`, RFC 5861 section 3), which Fetch then serves and validates in the background; and `No-Vary-Search` (a draft), reusing a response for a URL that differs only in the query parameters it names. Entries are kept per network partition key and live in memory or on disk, within a size limit.

Not here: the cache modes, conditional request headers, and when to look in the cache, which are the Fetch standard's and live in `Fetch`; shared-cache rules (`s-maxage`, `proxy-revalidate`, `Authorization`), since a browser's cache is private; combining parts other than a start and its rest.

## Contract

Exposed, all `Sendable`:

- `PrivateCache`: `init(store:clock:maximumBodySize:)`, an `HTTPCachePartition` (`Fetch`). Give it to `Fetcher(httpCache:)`.
- `CacheStore`: `entries(for:)`, `put(_:replacing:)`, `removeAll(for:)`. `MemoryCacheStore(capacity:)` drops the entries stored longest ago past its capacity; `DiskCacheStore(folder:capacity:)` keeps one binary property list per primary key, named by its SHA-256, and past `capacity` (256 MiB by default) removes the files stored longest ago; `size`.
- `CacheEntry` (`Codable`): `id`, `primaryKey`, `selectingHeaders`, `status`, `statusMessage`, `headers`, `body`, `requestTime`, `responseTime`, `url` (only for a response with `No-Vary-Search`); `CacheEntry.Field`.
- `CacheClock` (`now()`) and `SystemCacheClock`.

Consumed: `Fetch` (`HTTPCachePartition`, `StoredResponse`, `Request`, `Response`, `HeaderList`), `WebURL` (resolving `Location` and `Content-Location`, origins), `WebSecurity` (structured fields, for `No-Vary-Search`), `FormEncoding` (`URLSearchParams`, for comparing queries). Foundation and CryptoKit from the system.

## Conformance

[http-tests/cache-tests](https://github.com/http-tests/cache-tests) (BSD-3-Clause, Mark Nottingham) at `3942fbfe1f6d23406e55b4120cde61da98080539`, the 387 tests a browser's cache runs (not `browser_skip`, not `cdn_only`). `script/test` runs them from the committed export; `script/bootstrap` fetches the suite only for the report's commit.

`CacheTestsConformanceTests` runs each test the way the suite's browser runner does: `CacheTestRun` ports `test-engine/client/test.mjs` (requests, `checkResponse`, the body check, `checkServerRequests`), and `CacheTestServer` ports `test-engine/server/handle-test.mjs` as a fake network under `Fetcher`, with `PrivateCache` in Fetch's default cache mode, each request with a client (the test page, as in the browser runner, so stale-while-revalidate responses are served), a yield after each response so a background revalidation finishes, and a `TestClock` that a pause moves by three seconds. Failure messages are upstream's; `HTTPCACHE_PRINT_FAILURES=1 script/test` prints them.

| Suite file | Passing | Total |
| --- | ---: | ---: |
| all 26 | 355 | 387 |

The ratchet: `Tests/ExpectedFailures/cache-tests/<suite id>.txt` lists the test ids expected to fail. `HTTPCACHE_UPDATE_EXPECTED_FAILURES=1 script/test` rewrites the lists; check that the diff only removes lines. Of the 32, 4 are `required`: serving stale on a disconnect when `must-revalidate` or `no-cache` forbids it (upstream wants a 504, which only a proxy can give; a browser's fetch rejects, as here), and `Set-Cookie` in a cached response (Fetch's filtered response hides it, as a browser's does). The rest are `optimal` or `check`: a `Warning` header on a stale response (RFC 9111 dropped it), serving stale on a 503 without `stale-if-error`, storing partial content whose `Content-Range` disagrees with its body, freshening with a 410 to `HEAD`, repeated or malformed `max-age`, and interim responses (Fetch skips them).

web-platform-tests' `fetch/http-cache/*.any.js` (BSD-3-Clause) at `81d7e265a21b36ca4e752e6359d2024d8fffba78`, Fetch's pin, the 12 files that need no frames, popups, or authentication; they report in Fetch's "wpt fetch" row. `script/bootstrap` fetches the suite's `fetch` folder for the report's commit; the tests read `Tests/Fixtures/wpt-http-cache/`, each file's tests as its `run_tests()` call receives them, exported by `script/export-wpt-http-cache` (Node, by hand). `WPTHTTPCacheTests` runs them as a browser page would: `WPTHTTPCacheRun` ports `http-cache.js` (templates, `fetch()` from the page in "cors" mode, `checkResponse`, the body check, `checkRequests`), and `WPTHTTPCacheServer` ports `resources/http-cache.py` as a fake network, its data given rather than sent in `Test-Requests`. The ratchet's lists are `Tests/ExpectedFailures/wpt/fetch/http-cache/<file>.txt`, by subtest name.

| File | Passing | Total |
| --- | ---: | ---: |
| `304-update.any.js` | 5 | 5 |
| `cache-mode.any.js` | 5 | 5 |
| `cc-request.any.js` | 12 | 12 |
| `credentials.tentative.any.js` | 2 | 2 |
| `freshness.any.js` | 17 | 17 |
| `heuristic.any.js` | 17 | 17 |
| `invalidate.any.js` | 15 | 15 |
| `no-vary-search.tentative.any.js` | 13 | 13 |
| `partial.any.js` | 5 | 9 |
| `post-patch.any.js` | 0 | 2 |
| `status.any.js` | 26 | 26 |
| `vary.any.js` | 14 | 14 |

The 6 failures: the four 206 tests whose `Content-Range` disagrees with the body (as in cache-tests); and `post-patch`, which has no right answer: its second request expects the server's default body from a response it expects from the cache, which holds the first body.

The same export holds `fetch/api/request/request-cache-*.any.js`, in `Tests/Fixtures/wpt-request-cache/`, with `now` the test clock's start. `WPTRequestCacheTests` runs each test twice, with an `ETag` and with a `Last-Modified`, as upstream does: `WPTRequestCacheRun` ports `request-cache.js`'s `make_test` (one URL fetched once per cache mode, then what the server saw), and `WPTRequestCacheServer` ports `resources/cache.py` for every origin. Lists are `Tests/ExpectedFailures/wpt/fetch/api/request/<file>.txt`.

| File | Passing | Total |
| --- | ---: | ---: |
| `request-cache-default-conditional.any.js` | 40 | 40 |
| `request-cache-default.any.js` | 8 | 8 |
| `request-cache-force-cache.any.js` | 16 | 16 |
| `request-cache-no-cache.any.js` | 4 | 4 |
| `request-cache-no-store.any.js` | 8 | 8 |
| `request-cache-only-if-cached.any.js` | 14 | 14 |
| `request-cache-reload.any.js` | 12 | 12 |

Upstream's server-state check never fails for an expected header the server did not see (its last loop tests headers it has just deleted), so the port lets that pass too, and `force-cache` with `Vary: *` passes without the validators it expects.

`PrivateCacheTests` covers what the suites do not: streamed bodies, the disk store, `Age`.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **`No-Vary-Search` is parsed as WICG's proposal had it, which the pinned tentative web-platform-tests check: `params` may be a boolean, and `except` counts only beside `params` that is true.** The IETF draft now takes `params` only as a list and reads `except` alone; revisit when the tests follow it. Unknown keys are ignored, as the draft says. A response with it is stored under a primary key without the query (`no-vary-search` before the URL) and keeps its URL in `CacheEntry.url`; a request looks there only when nothing stored for its exact URL matches, and storing one removes what is stored for the exact URL, so an older response cannot shadow it. An unsafe request removes every such response for the path, whatever the query, which the draft allows. A 206 with it is stored as if it had none. Rejected: a primary key without the query for every response (every query of a path in one disk file, and every stored entry's key changes), and the draft's index of the latest `No-Vary-Search` per path (a second structure to keep in step, for a lookup the key already gives).
- **Responses to requests with and without credentials are stored apart**, by Firefox's rule that the tentative web-platform-tests expect, before whatwg/fetch#1253 settles: a request without credentials (Fetch's includeCredentials, worked out here from the credentials mode and response tainting, which Fetch keeps internal) has `anonymous` in its primary key; one with them keeps the key it had, so stored entries are still found. An unsafe request invalidates both. Rejected: one shared entry, as the standard has it today, which lets an anonymous request be answered with a response personalised by cookies.
- **A request's `max-age=0` always validates** (but a fresh `immutable` response), though section 5.2.1.1 allows an age of 0: ages are whole seconds, so a response stored a moment ago has age 0, and Fetch's "no-cache" mode sends `max-age=0` to mean "validate whatever matches". Rejected: Fetch validating every stored response in "no-cache" mode, which would also validate `immutable` ones on a reload.
- **web-platform-tests' `fetch/http-cache` and `request-cache` tests are exported to JSON by Node and committed, like cache-tests.** The files build their tests with a little JavaScript (loops over statuses, `http_content()`, `location`, `now`), which `script/export-wpt-http-cache` evaluates with `http_content()` made deterministic and `new Date()` the test clock's start. Rejected: evaluating them in JavaScriptCore at test time (Fetch's subtest counter does, but the tests would then depend on a JavaScript engine to read data), and transcribing them by hand. The port keeps `http-cache.js`'s quirks: a sent header is compared only when its third member is `true`, a request marked `skip` shifts the data of the requests after it, and a request that never reached the server fails only when its entry is checked.

- **`Accept-Language` is matched as a set of lowercased ranges with their qvalues, and a request whose only first choice is the stored `Content-Language`, exactly, is given that response.** A range is not matched by prefix (`de` to `de-CH`, either way), and two first choices of equal quality do not count as preferring either, since the server may hold a variant for each. Other `Vary`ing fields are still compared as they are.
- **`immutable` is applied in the cache alone: a fresh `immutable` response ignores the request's `max-age`**, which Fetch's "no-cache" mode (a reload) sends. A force reload is Fetch's "reload" or "no-store" mode, which never asks the cache, so Fetch needs no flag for it. Request `no-cache` and `Pragma` still validate.
- **`must-understand` treats as understood the statuses stored by default plus 302, 303, and 307.** With one, `no-store` is ignored; with any other, the response is not stored even without `no-store`.
- **A `POST` response is stored, as the response to a `GET` of its URL, only with `max-age` or `Expires` and a `Content-Location` that resolves to the request's URL.** Fetch invalidates the URL first (the `POST` is unsafe), then stores it.

- **`no-store` and `only-if-cached` in a request's `Cache-Control` are read in `PrivateCache.storedResponse(for:)`, not mapped to Fetch's cache modes.** `no-store` selects nothing (and, as before, stores nothing); `only-if-cached` gets the stored response if it needs no validation, else a 504 the cache makes, which Fetch serves because it needs none (RFC 9111 section 5.2.1.7). Rejected: turning the directives into Fetch's `no-store` and `only-if-cached` modes, which differ (the mode's miss is a network error, not a 504; the mode reuses stale responses) and would put RFC 9111's request directives in Fetch, beside the other ones read here.
- **The cache is partitioned inside one `PrivateCache`, by putting the request's `networkPartitionKey` (Fetch: the site of the client's top-level origin) in front of the URL in the primary key.** Every lookup, store, freshening, and invalidation reads the key from the request it is given, so `HTTPCachePartition` and the app's wiring do not change, and one size limit covers every partition. A request with no client (the address bar) is in a partition of its own, keyed by the URL alone, as entries stored before partitioning were; the Fetch standard gives such a request no cache at all, which would leave top-level navigations uncached until navigations have clients. Rejected: a `PrivateCache` per key behind a new protocol in Fetch (a contract change on both sides and the app, and a size limit per partition).
- **A stored 206 must hold exactly the bytes its `Content-Range` names**, else it is not stored: slicing a range out of a body that disagrees with its range would serve the wrong bytes. cache-tests' four `partial-store-partial-*` tests send `bytes 4-9/10` with a five-byte body, so they stay expected failures. A 206 never replaces a stored complete response and is never served to a request without `Range`; a request with several ranges is not answered from the cache. Rejected: trusting the body's length over `Content-Range`, which would make those tests pass by serving bytes the origin did not send for those positions.
- **`stale-if-error` is applied where Fetch hands the cache the network's answer** (`store(_:for:)`): for a 500, 502, 503, or 504 within the stored response's or the request's window, the stored response is returned instead, unless `must-revalidate` or `no-cache` forbids serving it stale. A network error reaches the cache only through `responseAfterNetworkError(validating:for:)`, which Fetch calls when a validation fails (not when nothing was stored, and not when cancelled): the stored response is served however stale, or within its `stale-if-error` window if it has one, with the same two directives forbidding it. Rejected: offering the cache every network error, which would add a lookup to every failed miss for nothing; and serving stale on any 5xx without `stale-if-error` (`stale-503`), which RFC 9111 section 4.2.4 does not allow.
- **A 200 to `HEAD` freshens the stored `GET` response it describes** (section 4.3.5), when its `ETag`, `Last-Modified`, and `Content-Length` (those it has) agree, and the `HEAD` is answered from the freshened response; when they disagree, every stored response for the URL is removed. Other statuses to `HEAD` change nothing, as the section speaks only of 200.
- **The `check` tests that ask whether repeated, decimal, or malformed `max-age` is still used are left failing**: section 4.2.1 lets a cache treat such a response as stale, which this one does, and those tests have no right answer.
- **The suite's own JSON export is committed as a fixture, `Tests/Fixtures/cache-tests/tests.json`, with its license; the suite itself is not fetched at test time.** The repo's rule is to fetch suites, never commit them, but this suite's tests are JavaScript modules (templates merged at import), and only Node can turn them into data; `test-engine/export.mjs` upstream exists to print exactly this JSON. Committing the export keeps Node out of CI and `script/bootstrap`, and the tests are the suite's data, unchanged. `script/export-cache-tests` regenerates the folder from the pinned commit (it fetches the suite with `script/fetch-suite` and needs Node). The BSD-3-Clause license allows redistribution with its notice, which is `LICENSE.md` beside it. Rejected: running Node in `script/bootstrap` (a new tool for every machine and CI for one package), and transcribing the tests into Swift by hand (480 tests, and the transcription would drift).
- **The port follows upstream's client and server line for line, including their quirks**: a `[name, value]` entry in `expected_response_headers_missing` never fails (upstream looks the header up the wrong way), a 304 without `Server-Request-Count` counts as cached, and the server answers 999 when a request it expected to be conditional is not. A test that the browser runner skips is not run.
- **A delta-seconds value is clamped to 2^31 and an age or lifetime is computed in clamped whole seconds** (RFC 9111 section 1.2.2). Before, a huge `Age` or `max-age` made the conversion from `Double` trap, and the test process hung.

- **The cache stores decoded bodies, whole, and only for `GET`** (and a `POST` that names its own URL, above). Fetch decodes content codings before the cache sees a response, so the stored body is what a reader reads; `Content-Encoding` stays in the stored header fields, as Fetch keeps it in every response. A streamed body is stored as it is read (`StoringBodyReader`), once it ends, and before its reader sees the end, so the next request finds it; one larger than `maximumBodySize` (16 MiB), or dropped or failed partway, is not stored. Rejected: reading the body to the end before handing the response on, which would undo streaming.
- **`request_time` and `response_time` are both the moment the cache is given the response.** Fetch's seam does not pass the time the request went out, so section 4.2.3's response delay is 0 and the age is the larger of the apparent age (`response_time` minus `Date`) and `Age`. Freshening sets both to the moment of the 304.
- **A stored response is found by the URL without its fragment; a request is matched with `Vary` by each named field's values, split at commas, trimmed, and joined.** Several entries may share a URL, one per `Vary` selection; a new response replaces the ones its request would have selected. `Vary: *` is never stored, since it never matches.
- **Freshness follows section 4.2.1 in order: `max-age`, then `Expires` minus `Date`, then a tenth of the time since `Last-Modified`** for the statuses that allow a heuristic or a `public` response. A repeated or invalid `max-age`, or an invalid `Expires` (such as `0`), makes the lifetime 0. `Date` missing or invalid is the time the response was received.
- **The disk store is one binary property list per primary key.** Entries are few per key and small next to their bodies, and `PropertyListEncoder` is in the system. Past its capacity it removes the files stored longest ago, ordered by modification date for files it finds at start and by its own count after that (two writes in one instant would tie on dates). Rejected: SQLite (more machinery than a key-value folder needs here) and one file per entry (a key's `Vary` variants would need an index). A body is coded as `Data` (`CacheEntry+Coding`): coded as the `[UInt8]` it is, it was a number per byte, and reading a 1 MB page back took 3.2 s (#763). Files written before that fail to decode and are replaced, as any unreadable file is.
- **The main type is `PrivateCache`, not `HTTPCache`**, so it does not share the module's name, and because RFC 9111 calls a user agent's cache a private cache.
