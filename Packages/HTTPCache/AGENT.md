# HTTPCache

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

A private HTTP cache, [RFC 9111](https://www.rfc-editor.org/rfc/rfc9111), plugged into Fetch as its `HTTPCachePartition`: what may be stored (section 3), freshening with a 304 (3.2 and 4.3.4), matching a request with `Vary` (4.1), freshness lifetimes and ages (4.2), when a stored response must be validated (4.2, 5.2, 5.4), `Age` on what it serves (5.1), and invalidation after an unsafe method (4.4). Entries live in memory or on disk.

Not here: the cache modes, conditional request headers, and when to look in the cache, which are the Fetch standard's and live in `Fetch`; shared-cache rules (`s-maxage`, `proxy-revalidate`, `Authorization`), since a browser's cache is private; storing partial content (206) and answering `Range` requests; storing `HEAD` responses or freshening with them (4.3.5); `stale-while-revalidate` and `stale-if-error` (RFC 5861); partitioning by network partition key (Fetch has one partition until there is a client).

## Contract

Exposed, all `Sendable`:

- `PrivateCache`: `init(store:clock:maximumBodySize:)`, an `HTTPCachePartition` (`Fetch`). Give it to `Fetcher(httpCache:)`.
- `CacheStore`: `entries(for:)`, `put(_:replacing:)`, `removeAll(for:)`. `MemoryCacheStore(capacity:)` drops the entries stored longest ago past its capacity; `DiskCacheStore(folder:)` keeps one binary property list per primary key, named by its SHA-256.
- `CacheEntry` (`Codable`): `id`, `primaryKey`, `selectingHeaders`, `status`, `statusMessage`, `headers`, `body`, `requestTime`, `responseTime`; `CacheEntry.Field`.
- `CacheClock` (`now()`) and `SystemCacheClock`.

Consumed: `Fetch` (`HTTPCachePartition`, `StoredResponse`, `Request`, `Response`, `HeaderList`), `WebURL` (resolving `Location` and `Content-Location`, origins). Foundation and CryptoKit from the system.

## Conformance

The HTTP caching tests ([http-tests/cache-tests](https://github.com/http-tests/cache-tests)) are ported in a later pull request. Until then, `PrivateCacheTests` runs the cache through `Fetcher` against `TestOrigin`, a fake origin, with `TestClock`, a clock the tests move.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **The cache stores decoded bodies, whole, and only for `GET`.** Fetch decodes content codings before the cache sees a response, so the stored body is what a reader reads; `Content-Encoding` stays in the stored header fields, as Fetch keeps it in every response. A streamed body is stored as it is read (`StoringBodyReader`), once it ends, and before its reader sees the end, so the next request finds it; one larger than `maximumBodySize` (16 MiB), or dropped or failed partway, is not stored. Rejected: reading the body to the end before handing the response on, which would undo streaming.
- **`request_time` and `response_time` are both the moment the cache is given the response.** Fetch's seam does not pass the time the request went out, so section 4.2.3's response delay is 0 and the age is the larger of the apparent age (`response_time` minus `Date`) and `Age`. Freshening sets both to the moment of the 304.
- **A stored response is found by the URL without its fragment; a request is matched with `Vary` by each named field's values, split at commas, trimmed, and joined.** Several entries may share a URL, one per `Vary` selection; a new response replaces the ones its request would have selected. `Vary: *` is never stored, since it never matches.
- **Freshness follows section 4.2.1 in order: `max-age`, then `Expires` minus `Date`, then a tenth of the time since `Last-Modified`** for the statuses that allow a heuristic or a `public` response. A repeated or invalid `max-age`, or an invalid `Expires` (such as `0`), makes the lifetime 0. `Date` missing or invalid is the time the response was received.
- **The disk store is one binary property list per primary key.** Entries are few per key and small next to their bodies, and `PropertyListEncoder` is in the system. There is no size limit on disk yet. Rejected: SQLite (more machinery than a key-value folder needs here) and one file per entry (a key's `Vary` variants would need an index).
- **The main type is `PrivateCache`, not `HTTPCache`**, so it does not share the module's name, and because RFC 9111 calls a user agent's cache a private cache.
