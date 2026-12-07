# HTTPCache

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

A private HTTP cache, [RFC 9111](https://www.rfc-editor.org/rfc/rfc9111), plugged into Fetch as its `HTTPCachePartition`: what may be stored (section 3), freshening with a 304 (3.2 and 4.3.4), matching a request with `Vary` (4.1), freshness lifetimes and ages (4.2), when a stored response must be validated (4.2, 5.2, 5.4), `Age` on what it serves (5.1), invalidation after an unsafe method (4.4), freshening with a 200 to `HEAD` (4.3.5), storing 206 responses and answering single ranges from stored responses (3.4), and `stale-if-error` for a 5xx (RFC 5861 section 4). Entries are kept per network partition key and live in memory or on disk, within a size limit.

Not here: the cache modes, conditional request headers, and when to look in the cache, which are the Fetch standard's and live in `Fetch`; shared-cache rules (`s-maxage`, `proxy-revalidate`, `Authorization`), since a browser's cache is private; combining stored parts or asking only for the missing range (#535); `stale-while-revalidate`, which Fetch must serve and revalidate in the background (#534); `stale-if-error` when the network fails without a response (Fetch does not ask the cache then).

## Contract

Exposed, all `Sendable`:

- `PrivateCache`: `init(store:clock:maximumBodySize:)`, an `HTTPCachePartition` (`Fetch`). Give it to `Fetcher(httpCache:)`.
- `CacheStore`: `entries(for:)`, `put(_:replacing:)`, `removeAll(for:)`. `MemoryCacheStore(capacity:)` drops the entries stored longest ago past its capacity; `DiskCacheStore(folder:capacity:)` keeps one binary property list per primary key, named by its SHA-256, and past `capacity` (256 MiB by default) removes the files stored longest ago; `size`.
- `CacheEntry` (`Codable`): `id`, `primaryKey`, `selectingHeaders`, `status`, `statusMessage`, `headers`, `body`, `requestTime`, `responseTime`; `CacheEntry.Field`.
- `CacheClock` (`now()`) and `SystemCacheClock`.

Consumed: `Fetch` (`HTTPCachePartition`, `StoredResponse`, `Request`, `Response`, `HeaderList`), `WebURL` (resolving `Location` and `Content-Location`, origins). Foundation and CryptoKit from the system.

## Conformance

[http-tests/cache-tests](https://github.com/http-tests/cache-tests) (BSD-3-Clause, Mark Nottingham) at `3942fbfe1f6d23406e55b4120cde61da98080539`, the 387 tests a browser's cache runs (not `browser_skip`, not `cdn_only`). `script/test` runs them; there is nothing to bootstrap.

`CacheTestsConformanceTests` runs each test the way the suite's browser runner does: `CacheTestRun` ports `test-engine/client/test.mjs` (requests, `checkResponse`, the body check, `checkServerRequests`), and `CacheTestServer` ports `test-engine/server/handle-test.mjs` as a fake network under `Fetcher`, with `PrivateCache` in Fetch's default cache mode and a `TestClock` that a pause moves by three seconds. Failure messages are upstream's; `HTTPCACHE_PRINT_FAILURES=1 script/test` prints them.

| Suite file | Passing | Total |
| --- | ---: | ---: |
| all 26 | 339 | 387 |

The ratchet: `Tests/ExpectedFailures/cache-tests/<suite id>.txt` lists the test ids expected to fail. `HTTPCACHE_UPDATE_EXPECTED_FAILURES=1 script/test` rewrites the lists; check that the diff only removes lines. Of the 48, 5 are `required`: serving stale on a disconnect when `must-revalidate` or `no-cache` forbids it (upstream wants a 504, which only a proxy can give; a browser's fetch rejects, as here), the `stale-while-revalidate` window (#534), and `Set-Cookie` in a cached response (Fetch's filtered response hides it, as a browser's does). The rest are `optimal` or `check`: `stale-while-revalidate` and `stale-if-error` on a disconnect, storing partial content whose `Content-Range` disagrees with its body, completing a stored part (#535), `immutable`, normalizing `Vary`ing values, freshening with a 410 to `HEAD`, repeated or malformed `max-age`, `Cache-Control` in requests (`only-if-cached`, `no-store`), `POST` responses with `Content-Location`, interim responses (Fetch skips them), and `must-understand`.

`PrivateCacheTests` covers what the suite does not: streamed bodies, the disk store, `Age`.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **The cache is partitioned inside one `PrivateCache`, by putting the request's `networkPartitionKey` (Fetch: the site of the client's top-level origin) in front of the URL in the primary key.** Every lookup, store, freshening, and invalidation reads the key from the request it is given, so `HTTPCachePartition` and the app's wiring do not change, and one size limit covers every partition. A request with no client (the address bar) is in a partition of its own, keyed by the URL alone, as entries stored before partitioning were; the Fetch standard gives such a request no cache at all, which would leave top-level navigations uncached until navigations have clients. Rejected: a `PrivateCache` per key behind a new protocol in Fetch (a contract change on both sides and the app, and a size limit per partition).
- **A stored 206 must hold exactly the bytes its `Content-Range` names**, else it is not stored: slicing a range out of a body that disagrees with its range would serve the wrong bytes. cache-tests' four `partial-store-partial-*` tests send `bytes 4-9/10` with a five-byte body, so they stay expected failures. A 206 never replaces a stored complete response and is never served to a request without `Range`; a request with several ranges is not answered from the cache. Rejected: trusting the body's length over `Content-Range`, which would make those tests pass by serving bytes the origin did not send for those positions.
- **`stale-if-error` is applied where Fetch hands the cache the network's answer** (`store(_:for:)`): for a 500, 502, 503, or 504 within the stored response's or the request's window, the stored response is returned instead, unless `must-revalidate` or `no-cache` forbids serving it stale. A network error never reaches the cache, so a disconnect is not covered. Rejected: serving stale on any 5xx without `stale-if-error` (`stale-503`), which RFC 9111 section 4.2.4 does not allow.
- **A 200 to `HEAD` freshens the stored `GET` response it describes** (section 4.3.5), when its `ETag`, `Last-Modified`, and `Content-Length` (those it has) agree, and the `HEAD` is answered from the freshened response; when they disagree, every stored response for the URL is removed. Other statuses to `HEAD` change nothing, as the section speaks only of 200.
- **The `check` tests that ask whether repeated, decimal, or malformed `max-age` is still used are left failing**: section 4.2.1 lets a cache treat such a response as stale, which this one does, and those tests have no right answer.
- **The suite's own JSON export is committed as a fixture, `Tests/Fixtures/cache-tests/tests.json`, with its license; the suite itself is not fetched at test time.** The repo's rule is to fetch suites, never commit them, but this suite's tests are JavaScript modules (templates merged at import), and only Node can turn them into data; `test-engine/export.mjs` upstream exists to print exactly this JSON. Committing the export keeps Node out of CI and `script/bootstrap`, and the tests are the suite's data, unchanged. `script/export-cache-tests` regenerates the folder from the pinned commit (it fetches the suite with `script/fetch-suite` and needs Node). The BSD-3-Clause license allows redistribution with its notice, which is `LICENSE.md` beside it. Rejected: running Node in `script/bootstrap` (a new tool for every machine and CI for one package), and transcribing the tests into Swift by hand (480 tests, and the transcription would drift).
- **The port follows upstream's client and server line for line, including their quirks**: a `[name, value]` entry in `expected_response_headers_missing` never fails (upstream looks the header up the wrong way), a 304 without `Server-Request-Count` counts as cached, and the server answers 999 when a request it expected to be conditional is not. A test that the browser runner skips is not run.
- **A delta-seconds value is clamped to 2^31 and an age or lifetime is computed in clamped whole seconds** (RFC 9111 section 1.2.2). Before, a huge `Age` or `max-age` made the conversion from `Double` trap, and the test process hung.

- **The cache stores decoded bodies, whole, and only for `GET`.** Fetch decodes content codings before the cache sees a response, so the stored body is what a reader reads; `Content-Encoding` stays in the stored header fields, as Fetch keeps it in every response. A streamed body is stored as it is read (`StoringBodyReader`), once it ends, and before its reader sees the end, so the next request finds it; one larger than `maximumBodySize` (16 MiB), or dropped or failed partway, is not stored. Rejected: reading the body to the end before handing the response on, which would undo streaming.
- **`request_time` and `response_time` are both the moment the cache is given the response.** Fetch's seam does not pass the time the request went out, so section 4.2.3's response delay is 0 and the age is the larger of the apparent age (`response_time` minus `Date`) and `Age`. Freshening sets both to the moment of the 304.
- **A stored response is found by the URL without its fragment; a request is matched with `Vary` by each named field's values, split at commas, trimmed, and joined.** Several entries may share a URL, one per `Vary` selection; a new response replaces the ones its request would have selected. `Vary: *` is never stored, since it never matches.
- **Freshness follows section 4.2.1 in order: `max-age`, then `Expires` minus `Date`, then a tenth of the time since `Last-Modified`** for the statuses that allow a heuristic or a `public` response. A repeated or invalid `max-age`, or an invalid `Expires` (such as `0`), makes the lifetime 0. `Date` missing or invalid is the time the response was received.
- **The disk store is one binary property list per primary key.** Entries are few per key and small next to their bodies, and `PropertyListEncoder` is in the system. Past its capacity it removes the files stored longest ago, ordered by modification date for files it finds at start and by its own count after that (two writes in one instant would tie on dates). Rejected: SQLite (more machinery than a key-value folder needs here) and one file per entry (a key's `Vary` variants would need an index).
- **The main type is `PrivateCache`, not `HTTPCache`**, so it does not share the module's name, and because RFC 9111 calls a user agent's cache a private cache.
