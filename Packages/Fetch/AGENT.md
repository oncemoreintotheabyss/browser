# Fetch

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The [Fetch standard](https://fetch.spec.whatwg.org/) as far as a document loader needs it, with seams for the rest: requests and responses, header lists and the standard's header classes, methods, "fetch", "main fetch", "scheme fetch" (`about:blank`, `data:`, `file:`, HTTP(S)), "HTTP fetch", "HTTP-redirect fetch" (Fetch follows redirects, not the HTTP library), the request headers of "HTTP-network-or-cache fetch", filtered responses, `nosniff` blocking, port blocking, the `data:` URL processor, and the Referrer Policy standard's policy parsing and "determine request's referrer". The HTTP layer is HTTP/1.1 over Network.framework.

Cookies are read and stored through a `CookieStore` from the `Cookies` package; the cookie algorithms live there.

Not here (see Seams): CORS, the HTTP cache, service workers, authentication, Content Security Policy, mixed content, HSTS, integrity, the `fetch()` JavaScript API, and content sniffing (that is `MIMESniffing`, used by the loader after fetching).

## Contract

Exposed, all `Sendable`:

- `Fetcher`: `init(network:userAgent:cookieStore:)` (a `Cookies.CookieStore`, `nil` for no cookies), `fetch(_ request: Request) async -> Response`. Never throws; failures are network errors.
- `Request`: `method`, `urlList`, `url`, `currentURL`, `headerList`, `body` (bytes), `mode`, `credentialsMode`, `redirectMode`, `cacheMode`, `serviceWorkersMode`, `origin` (`RequestOrigin`), `referrer` (`Referrer`), `referrerPolicy`, `policyContainerReferrerPolicy`, `destination`, `initiator`, `isLocalURLsOnly`, `isUnsafeRequest`, `usesCORSPreflight`, `redirectCount`, `responseTainting`, `isNavigationRequest`; `Request.navigation(to:referrer:)` for a document.
- `Response`: `type` (`ResponseType`, `.error` for a network error), `status`, `statusMessage`, `headerList`, `body` (`ResponseBody`: `.bytes` or `.stream`, `allBytes()`), `urlList`, `url`, `internalResponse`, `networkError` (`NetworkError`: `kind` and `message`), `isNetworkError`, `contentType`, `mimeType`, `isNoSniff`, `locationURL(requestFragment:)`.
- `NetworkError.Kind`: `blocked`, `badServerResponse`, `cannotConnect`, `cannotFindHost`, `cancelled`, `connectionLost`, `fileNotFound`, `notConnectedToInternet`, `secureConnectionFailed`, `timedOut`, `other`. It is the reason a browser shows; it is not in the standard and never reaches a page.
- `Header` (`isName`, `isValue`, `normalize`, `isForbiddenRequestHeader`, `isCORSSafelistedRequestHeader`, `isNoCORSSafelistedRequestHeader`, `isForbiddenResponseName`, `isCORSSafelistedResponseName`, `isPrivilegedNoCORSName`, `requestBodyNames`, `corsNonWildcardNames`), `HeaderList` (`contains`, `get`, `getDecodeAndSplit`, `append`, `delete`, `set`, `combine`, `sortedAndCombined`, `corsUnsafeRequestHeaderNames`), `Method` (`init?(normalizing:)`, `isForbidden`, `isCORSSafelisted`), `RangeHeaderValue`, `Status`.
- `RequestMode`, `CredentialsMode`, `RedirectMode`, `CacheMode`, `ServiceWorkersMode`, `ResponseTainting`, `Initiator`, `Destination`, `Referrer`, `RequestOrigin`, with the standard's values as raw values.
- `ReferrerPolicy`: the nine values, `default`, `init(header:)`, `referrer(source:currentURL:)`, `stripped(_:originOnly:)`.
- `DataURL`: the `data:` URL processor, `mimeType` and `body`.
- `HTTPNetwork`: the protocol under "HTTP-network fetch", `send(_ request: Request) async throws -> Response`, which must not follow redirects. `NetworkFrameworkHTTP` is the real one (`timeout`); a thrown `NetworkError` keeps its kind.

Consumed: `WebURL` (URLs, origins, the URL setters), `Cookies` (`CookieStore`, `CookieRequest`, `SameSiteStatus`), and `MIMESniffing` (`MIMEType`, for "extract a MIME type" and the safelisted `Content-Type`). Foundation (`FileManager`), UniformTypeIdentifiers (a file's type), Compression (DEFLATE and Brotli), and Network.framework from the system.

## Conformance

Run `script/bootstrap` once, then `script/test`. web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`, the commit the other packages pin.

- `fetch/data-urls/resources/data-urls.json` 72 of 72 and `base64.json` 80 of 80, used as they are, through what `fetch(input)` does (the `Request` constructor's URL parsing and refusal of credentials, then fetch in "cors" mode).
- `referrer-policy/spec.src.json`, the data the generated `referrer-policy/gen/` tests come from, evaluated for a fetch subresource with the policy delivered by header (or none), each page scheme, target origin, and "no-redirect", "keep-origin", "swap-origin": 212 of 212 (`WPTReferrerPolicyTests` says what is left out).
- Ported from `fetch/api/redirect/`: `redirect-method.any.js` 14 of 14, `redirect-count.any.js` 10 of 10, `redirect-schemes.any.js` 6 of 6, `redirect-to-dataurl.any.js` 5 of 5, `redirect-mode.any.js` 50 of 60 (the ten failures are cross-origin requests in "cors" mode, which need CORS). The server side is `WPTRedirect`, a port of `fetch/api/resources/redirect.py`.
- Ported from `fetch/api/headers/` at the header list level (`HeaderListTests`): `headers-combine`, `headers-casing`, `headers-normalize`, `headers-errors`, `header-values`. The rest test the JavaScript `Headers` class (guards, iteration, records).

The ratchet: `Tests/ExpectedFailures/` mirrors upstream paths. `FETCH_UPDATE_EXPECTED_FAILURES=1 script/test` rewrites the lists; check that the diff only removes lines.

Tests never touch the network: `FixtureNetwork` serves `Tests/Fixtures/Responses/<name>.asis` (wptserve's raw-response format, read by the same HTTP/1.1 parser the real network uses) and runs `WPTRedirect`, and records every request it is sent. `NetworkFrameworkHTTP` itself is not exercised by the tests; its message writing and parsing are.

## Seams

- **CORS**: a cross-origin request in mode "cors" is a network error ("CORS requests are not supported yet") in main fetch step 12. The CORS check (4.10), the CORS-preflight fetch and cache (4.8, 4.9), the CORS-exposed header-name list (filtered responses keep only safelisted names), and `Access-Control-Expose-Headers` go there. `corsUnsafeRequestHeaderNames`, `Header.isCORSSafelistedRequestHeader`, and the `Origin` header are already here.
- **HTTP cache**: `httpNetworkOrCacheFetch` has no cache partition, which the standard turns into cache mode "no-store"; `CacheMode` and the conditional-header rules (steps 16 to 18) are here. Storing, validating, and invalidating go in that function between building `httpRequest` and calling the network.
- **Cookies**: done in `httpNetworkOrCacheFetch` through `Fetcher.cookieStore`. Without a client there is no site for cookies, so every request is same-site; a client's site for cookies goes into `Fetcher.cookieRequest(for:)`. The user's cookie policy (blocking third-party cookies) is not here.
- **Service workers**: `serviceWorkersMode` is kept; HTTP fetch step 3 (handle fetch) is not run.
- **Clients and policy containers**: there is no environment settings object. A request's origin "client" becomes an opaque origin, its referrer "client" becomes no referrer, and its policy container's referrer policy is `policyContainerReferrerPolicy`.
- **Authentication**: 401 and 407 handling, authentication entries, and URL credentials (steps 15 to 17 and 21 of HTTP-network-or-cache fetch).
- **Fetch metadata (`Sec-Fetch-*`), `Accept-Language`, priority, integrity metadata, CSP, mixed content, upgrade-insecure-requests, HSTS, the cross-origin resource policy check, ORB ("should response to request be blocked due to its MIME type"), timing info**: not done.
- **HTTP**: HTTP/1.1 only, one request per connection (`Connection: close`), bodies delivered all at once. Content codings `gzip`, `deflate`, and `br` are decoded; `zstd` waits for a decoder in the system. HTTP/2 and 3, connection reuse, streaming bodies as they arrive (`ResponseBody.stream` exists for it), and proxies are next.
- **`blob:` URLs** need a blob URL store: a network error for now.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Content codings are decoded in HTTP-network fetch with Apple's `Compression` framework, and `Accept-Encoding` offers exactly what it decodes: `gzip, deflate, br`.** Its headers list LZ4, ZLIB (raw DEFLATE), LZMA, Brotli, LZFSE, and buffer-only Apple formats; no Zstandard, so `zstd` is not offered. gzip's header and zlib's two-byte header are read here and the DEFLATE inside goes to `COMPRESSION_ZLIB`. `deflate` without a zlib header is taken as raw DEFLATE, as browsers do for servers that send it. Checksums and anything after the first gzip member are not checked, also as browsers do; `Compression` has no CRC-32. A list with an unknown coding is passed through untouched (the standard's "not supported"); data that does not decode is a `badServerResponse` network error, or an error from the body stream once the response has been handed on. Decoding happens in `Fetcher`, not in `HTTPNetwork`, so every network (and the fixtures) gets it, and a future cache stores decoded bodies. Rejected: `NSData.decompressed(using:)`, which needs the whole body and knows neither gzip's header nor zlib's.

- **Cookies come from a `CookieStore` the caller gives `Fetcher`, optional.** `nil` is the standard's "user agent configured to disable cookies", so tests and callers that want none pass nothing; the store is a protocol, so a private window and a profile can use different stores. A store that throws is treated as having no cookies and storing none: a broken store should not fail a page load. `Set-Cookie` values are passed one at a time from the unfiltered header list, never combined, and stored in HTTP-network-or-cache fetch right after the network returns, so each redirect hop stores its cookies against its own URL before the next hop asks for them. "Top-level navigation" is mode "navigate" with destination "document" (an iframe's is "iframe").

- **Conformance is reported as "wpt fetch" and "wpt referrer-policy" under the area "Networking"**. They were under "URL and encoding", the nearest area, until the template gained "Networking".

- **The HTTP layer is HTTP/1.1 written here over Network.framework, not `URLSession`.** App Transport Security applies to `URLSession` in an app and refuses plain `http` (found by the SwiftEngine agent loading `http://info.cern.ch` from the sandboxed app, whose generated Info.plist cannot express an `NSAppTransportSecurity` exception); Network.framework is not subject to it. `URLSession` would also follow redirects unless a delegate refuses them, keeps its own cookie and cache behavior that has to be switched off piece by piece, and reports failures as `URLError`. With a connection of our own, redirects, cookies, and caching are exactly what Fetch does, and failures map onto `NetworkError.Kind` from `NWError` (DNS, TLS, POSIX codes). The cost is writing HTTP/1.1 (`HTTP1Request`, `HTTP1ResponseParser`: chunked, `Content-Length`, close-delimited, interim 1xx, obsolete folding) and leaving HTTP/2 and content codings for later (see Seams). Rejected: `URLSession` with a redirect-refusing delegate (ATS, and a `URLSession.AsyncBytes` streaming version hung the Swift 6.4 compiler in SIL); `URLSession` for `https` and Network.framework for `http` (two behaviors for one standard).
- **A network error carries a `NetworkError` with a kind.** The standard's network error has no reason, but a browser's error page and SwiftEngine's `NavigationFailure` need one (host not found, timed out, TLS, no network). It rides on `Response.networkError` and is what `HTTPNetwork.send` throws.
- **Header names and values are `String`s whose code points are the bytes** (isomorphic decoding), not `[UInt8]`. Every comparison the standard makes is byte-case-insensitive ASCII, which these strings compare exactly, and Latin-1 bytes survive. Validity (`Header.isName`, `isValue`) is checked where outside input comes in, not on every construction.
- **"Get, decode, and split" and "collect an HTTP quoted string" are written here** although `MIMESniffing` has internal copies for "extract a MIME type": they are Fetch's algorithms, and making `MIMESniffing`'s public is a separate change to that package. Merge them when one of them changes.
- **The request is a value that main fetch, HTTP fetch, and HTTP-redirect fetch take `inout`**, so the URL list, redirect count, tainting, method, and referrer the standard mutates are visible in the response's URL list and to the next hop. "In parallel" is `async`.
- **Step 14's filtering runs after steps 16 to 22**, which change the internal response; the outcome is the same, and a filtered response keeps an immutable copy of its internal response.
- **`file:` URLs are read with `FileManager`, typed by extension through UniformTypeIdentifiers**, `GET` only, folders and unreadable files a `fileNotFound` network error. The standard leaves `file:` to the implementation; this is what the loader did before.
- **`about:blank` and `data:` are answered in scheme fetch exactly as the standard says**; other `about:` URLs are network errors (navigation handles them).
- **The ports of scripted WPT tests run through `Fetcher` with a fake network that records requests**, standing in for the echoing Python handlers. `WPTRedirect` ports `redirect.py` line for line. Rejected: hand-built expectation tables, which would test the port's reading of the standard rather than the code's.
- **The referrer policy port evaluates `spec.src.json` rather than the 1,800 generated pages**: the pages are generated from it, and its expectations are data.
- **The package is named `Fetch`** after the standard. Its top-level types `Request`, `Response`, `Method`, and `Header` collide with nothing top-level in Foundation, SwiftUI, Network, or UniformTypeIdentifiers (SwiftUI's `FetchRequest` is why the names are not prefixed). No type is named `Fetch`; the entry point is `Fetcher`.
