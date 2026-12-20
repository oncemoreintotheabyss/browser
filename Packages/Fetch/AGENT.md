# Fetch

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The [Fetch standard](https://fetch.spec.whatwg.org/) as far as a document loader needs it, with seams for the rest: requests and responses, header lists and the standard's header classes, methods, "fetch", "main fetch", "scheme fetch" (`about:blank`, `data:`, `file:`, HTTP(S)), "HTTP fetch", "HTTP-redirect fetch" (Fetch follows redirects, not the HTTP library), the request headers of "HTTP-network-or-cache fetch", filtered responses, `nosniff` blocking, port blocking, the `data:` URL processor, and the Referrer Policy standard's policy parsing and "determine request's referrer".
The HTTP layer is HTTP/1.1 and HTTP/2 over Network.framework.

Cookies are read and stored through a `CookieStore` from the `Cookies` package; the cookie algorithms live there.
Content Security Policy, mixed content, upgrade-insecure-requests, and HSTS are main fetch steps here that call `WebSecurity`, which has the algorithms.

Not here (see Seams): the HTTP cache, service workers, authentication, the `fetch()` JavaScript API, and content sniffing (that is `MIMESniffing`, used by the loader after fetching).

## Contract

Exposed, all `Sendable`:

- `Fetcher`: `init(network:userAgent:acceptLanguage:cookieStore:hstsStore:httpCache:corsPreflightCache:javaScriptSyntax:)` (an `Accept-Language` value, `AcceptLanguage.system` by default, `nil` for none; a `Cookies.CookieStore`, `nil` for no cookies; a `WebSecurity.HSTSStore`, `nil` for no HSTS; an `HTTPCachePartition`, `nil` for no cache; a `CORSPreflightCache`, a new one by default, `nil` for none; a `JavaScriptSyntaxChecking` for opaque-response blocking, `nil` to count every body that is not JSON as a script; a `ServerCredentialProvider`, `nil` to never prompt on a 401; `AuthenticationEntries`, a new one by default, `nil` for none), `fetch(_ request: Request) async -> Response`.
  Never throws; failures are network errors.
- `JavaScriptSyntaxChecking`: `parsesAsScript(_ source: String) -> Bool`, which the engine implements with its JavaScript parser; Fetch has none.
- `ServerCredentialProvider`: `credential(for:challenges:rejected:) async -> ServerCredential?` (nil gives up, and the 401 is the response) and `accept(_:for:) async` (the first time a credential gets through to an origin, to offer to save it).
  `ServerCredential`: `user`, `password`.
  `AuthenticationEntries`: `init()`, `removeAll()` (clear with cookies); shared by the copies of a `Fetcher` that holds it.
- `CORSPreflightCache`: `init(uptime:)` (a clock, for tests); kept in memory, shared by the copies of a `Fetcher` that holds it.
- `HTTPCachePartition`: what HTTP-network-or-cache fetch asks of an HTTP cache (RFC 9111): `storedResponse(for:) async -> StoredResponse?` (method, URL, and `Vary` matched, `Age` set), `store(_:for:) async -> Response` (returns the response to hand on; a streamed body is stored as it is read), `freshen(_:with:for:) async -> Response` (a 304's header fields into the stored response), `invalidate(for:response:) async`.
  `complete(_:with:for:) async -> Response?` (combining a stored part with the 206 that answered its `rangeToRequest`; nil by default).
  `responseAfterNetworkError(validating:for:) async -> Response?` (the stored response to serve stale when the request validating it got a network error other than a cancellation, RFC 9111 section 4.2.4; nil by default, which lets the error through).
  `StoredResponse`: `response`, `needsValidation`, `key`, `isStaleWhileRevalidate` (default false), `rangeToRequest` (default nil: a stored part offered to a request for the whole resource, whose rest Fetch asks for with `If-Range`).
  Fetch owns the cache modes and the conditional headers; the partition owns storability, matching, and freshness.
  `HTTPCache` is the real one.
- `Request`: `method`, `urlList`, `url`, `currentURL`, `headerList`, `body` (bytes), `mode`, `credentialsMode`, `redirectMode`, `cacheMode`, `serviceWorkersMode`, `origin` (`RequestOrigin`), `referrer` (`Referrer`), `referrerPolicy`, `policyContainerReferrerPolicy`, `destination`, `initiator`, `isLocalURLsOnly`, `isUnsafeRequest`, `usesCORSPreflight`, `redirectCount`, `responseTainting`, `isNavigationRequest`, `client` (`RequestClient`, `nil` for none), `cryptographicNonceMetadata`, `integrityMetadata`, `parserMetadata` (`WebSecurity.ParserMetadata`), `isFormSubmission`, `userActivation` and `isBrowserInitiated` (a navigation's, for `Sec-Fetch-User` and `Sec-Fetch-Site: none`), `usesURLCredentials` (the use-URL-credentials flag), `traversableForUserPrompts` (`TraversableForUserPrompts`: `.client` by default, `.noTraversable`, `.traversable`; a navigation sets `.traversable`), `networkPartitionKey` (the site of the client's top-level origin as text, nil with no client, unique per request for an opaque one: what the HTTP cache partitions by); `Request.navigation(to:referrer:)` for a document (from the address bar: browser-initiated and user-activated).
- `RequestClient`: what fetch reads from a request's client, made with `init(creationURL:origin:referrerPolicy:cspList:insecureRequestsPolicy:mixedContent:violationReporter:)` (all but the URL default from it): `creationURL` (what a referrer "client" becomes), `origin` (what an origin "client" becomes), `topLevelOrigin` (the top-level document's, defaulting to `origin`; connections are partitioned by its site), `hasCrossSiteAncestor` and `siteForCookies` (HTML's, for `SameSite` cookies), `isWindow` and `srcdocAncestorURL` (for the referrer), `referrerPolicy` (the policy container's), `cspList` (`WebSecurity.CSPList`, the policy container's), `insecureRequestsPolicy`, `mixedContent`, `embedderPolicy` (`EmbedderPolicyValue`, the policy container's, "unsafe-none" by default), and `violationReporter`, a `CSPViolationReporter` (`report(_ violation: CSPViolation) async`) that receives every CSP violation main fetch finds.
  The document layer makes one per document or worker.
- `Response`: `type` (`ResponseType`, `.error` for a network error), `status`, `statusMessage`, `headerList`, `corsExposedHeaderNames`, `requestIncludesCredentials`, `body` (`ResponseBody`: `.bytes` or `.stream`, `allBytes()`), `urlList`, `url`, `internalResponse`, `networkError` (`NetworkError`: `kind` and `message`), `isNetworkError`, `contentType`, `mimeType`, `isNoSniff`, `locationURL(requestFragment:)`.
- `NetworkError.Kind`: `blocked`, `badServerResponse`, `cannotConnect`, `cannotFindHost`, `cancelled`, `connectionLost`, `fileNotFound`, `notConnectedToInternet`, `secureConnectionFailed`, `timedOut`, `other`.
  It is the reason a browser shows; it is not in the standard and never reaches a page.
- `Header` (`isName`, `isValue`, `normalize`, `isForbiddenRequestHeader`, `isCORSSafelistedRequestHeader`, `isNoCORSSafelistedRequestHeader`, `isForbiddenResponseName`, `isCORSSafelistedResponseName`, `isPrivilegedNoCORSName`, `requestBodyNames`, `corsNonWildcardNames`), `HeaderList` (`contains`, `get`, `getDecodeAndSplit`, `append`, `delete`, `set`, `combine`, `sortedAndCombined`, `corsUnsafeRequestHeaderNames`, `extractTokens` giving `ExtractedHeaderValues`), `Method` (`init?(normalizing:)`, `isForbidden`, `isCORSSafelisted`, `isSafe`), `RangeHeaderValue`, `Status`.
- `RequestMode`, `CredentialsMode`, `RedirectMode`, `CacheMode`, `ServiceWorkersMode`, `ResponseTainting`, `Initiator`, `Destination`, `Referrer`, `RequestOrigin`, with the standard's values as raw values.
- `ReferrerPolicy`: the nine values, `default`, `init(header:)`, `referrer(source:currentURL:)`, `stripped(_:originOnly:)`.
- `DataURL`: the `data:` URL processor, `mimeType` and `body`.
- `HTTPNetwork`: the protocol under "HTTP-network fetch", `send(_ request: Request) async throws -> Response`, which must not follow redirects.
  `NetworkFrameworkHTTP` is the real one (`timeout`), speaking HTTP/2 to an `https` server that chooses `h2` by ALPN and HTTP/1.1 otherwise; a thrown `NetworkError` keeps its kind.

Consumed: `WebURL` (URLs, origins, the URL setters), `Cookies` (`CookieStore`, `CookieRequest`, `SameSiteStatus`), `WebSecurity` (`CSPList`, `CSPRequest`, `InsecureRequestsPolicy`, `MixedContent`, `HSTSStore`), `MIMESniffing` (`MIMEType`, for "extract a MIME type" and the safelisted `Content-Type`), `HPACK` (HTTP/2 header compression), `Infra` (forgiving-base64, isomorphic decode and encode, ASCII whitespace), and `Zstandard` (`ZstandardDecoder`, for `zstd`).
Foundation (`FileManager`), UniformTypeIdentifiers (a file's type), Compression (DEFLATE and Brotli), and Network.framework from the system.

## Conformance

Run `script/bootstrap` once, then `script/test`. web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`, the commit the other packages pin.
How many pass is on the conformance site's ["wpt fetch"](https://oncemoreintotheabyss.github.io/browser/spec/networking/wpt-fetch/) and ["wpt referrer-policy"](https://oncemoreintotheabyss.github.io/browser/spec/networking/wpt-referrer-policy/) pages.

- `fetch/data-urls/resources/data-urls.json` and `base64.json`, used as they are, through what `fetch(input)` does (the `Request` constructor's URL parsing and refusal of credentials, then fetch in "cors" mode).
- The generated `referrer-policy` files whose scenarios run in the top-level document (`gen/top.http-rp`, `gen/top.meta`, `gen/req.attr`, `gen/req.rel-noref`, and the `4K`, `4K-1`, and `4K+1` variants' `top.*`), one ratchet per file (`WPTReferrerPolicyGeneratedTests`): each file's `TestCase([...])` scenarios read with HTMLParser's tokenizer and JSParser, its policy from its `.headers` or `<meta name=referrer>`, and each scenario run at the request level (`ReferrerPolicyScenarioRun`) through `FixtureNetwork`, its `Referer` checked as upstream's `checkResult` does.
- Ported from `fetch/api/redirect/`: `redirect-schemes.any.js`, `redirect-to-dataurl.any.js`, `redirect-mode.any.js`, `redirect-referrer.any.js`, `redirect-referrer-override.any.js`, `redirect-origin.any.js` (its failures are in Decisions), `redirect-back-to-original-origin.any.js`.
  The server side is `WPTRedirect`, a port of `fetch/api/resources/redirect.py`, and `WPTInspectHeaders`, of `inspect-headers.py`; what the latter echoes is read from the last request the network received.
- Ported from `fetch/api/cors/`: `cors-basic.any.js`, `cors-no-preflight.any.js`, `cors-origin.any.js`, `cors-redirect.any.js`, `cors-multiple-origins.sub.any.js`, `cors-expose-star.sub.any.js`, `cors-filtering.sub.any.js`, and the preflight files: `cors-preflight.any.js`, `cors-preflight-star.any.js`, `cors-preflight-status.any.js`, `cors-preflight-not-cors-safelisted.any.js`, `cors-preflight-referrer.any.js`, `cors-preflight-redirect.any.js`, `cors-redirect-preflight.any.js`, `cors-preflight-safelist-value-size.any.js` (its failure is in Decisions), `cors-preflight-cache.any.js`, `cors-preflight-cache-tainted.any.js`, `cors-preflight-response-validation.any.js`, `cors-preflight-unterminated-body.any.js`, and `cors-redirect-credentials.any.js`, `cors-cookies.any.js`, `cors-cookies-redirect.any.js`.
  The server side is `WPTPreflight`, a port of `preflight.py` with its stash kept by `FixtureNetwork` (`clean-stash.py` fetches are left out, as every token is new), `WPTRedirect` (which answers a preflight as `redirect.py` does), and `WPTPipe`, wptserve's `header()` pipe on a fixture file (replacing a header of the same name, as wptserve's does).
  `WPTPage` keeps one `Fetcher`, so a page's fetches share a preflight cache.
  `cors-preflight-unterminated-body.any.js` runs against wptserve's own `preflight-unterminated-body.py`.
- Ported from `fetch/api/credentials/`: `cookies.any.js`.
  The cookie files run with an `InMemoryCookieStore` per test, so upstream's cleaning fetches are left out.
- Ported from `fetch/api/basic/`: `mode-same-origin.any.js`, `referrer.any.js`, `request-headers.any.js`, `scheme-others.sub.any.js`, `integrity.sub.any.js`, `mode-no-cors.sub.any.js`, `response-url.sub.any.js`, `request-referrer.any.js`, `request-headers-case.any.js`.
  `WPTRequestInit` does what the `Request` constructor does with the members these pass (a `Headers` with the "request" guard drops forbidden headers), with each JavaScript body given as the bytes and type "extract a body" makes; a missing file on a `web-platform.test` host is wptserve's 404.
- `fetch/api/request/request-bad-port.any.js`, through `Fetcher` from the test page in "no-cors" mode, with `FixtureNetwork` standing in for the file's proxy.
- `fetch/content-length/parsing.window.js`, over `resources/content-lengths.json`: each response is written as `content-length.py` writes it and read by `HTTP1ResponseParser`.
- Ported from `fetch/h1-parsing/`, the subtests that only call `fetch()`, each response read by `HTTP1ResponseParser` as the server writes it: `h1-parsing.tentative.html` (its failures are in Decisions), `lone-cr.window.js`, `status-code.window.js`, `resources-with-0x00-in-header.window.js`.
  The frame, script, and image subtests need a page.
- Ported from `fetch/cross-origin-resource-policy/`, the files that only call `fetch()`: `fetch.any.js`, `fetch.https.any.js`, `syntax.any.js`, `scheme-restriction.any.js`, against wptserve's `hello.py` and `redirect.py`.
- Ported from `fetch/metadata/`, the files that only call `fetch()`, from an `https` page: `fetch.https.sub.any.js`, `trailing-dot.https.sub.any.js`, `fetch-preflight.https.sub.any.js`, against `WPTEchoAsJSON` (`echo-as-json.py`).
  Each `promise_test` counts with the four `test`s it adds, one per header, as in a browser.
- The generated `fetch/metadata/generated/fetch.sub.html` and `fetch.https.sub.html`, against wptserve (`WPTFetchMetadataGeneratedTests`): each `promise_test` read from the page's script with JSParser (`FetchMetadataPromiseTest`: the origins `makeRequestURL` goes through, the `init`, and the header assertions), sent through `redirect.py` to `record-headers.py`, and its recorded headers fetched and checked.
  The other generated files load through elements, frames, navigations, and workers (#1036).
  `Sec-Fetch-Storage-Access` is not sent (#1213).
- Ported from `fetch/content-encoding/`, the files that only call `fetch()`: `gzip/`, `br/`, `zstd/`.
  The compressed files are served from the suite by `WPTStaticFile` (wptserve's static handler: a `.headers` file beside each, an `.asis` file as a whole response); `WPTBadContentEncoding` ports the `bad-*-body.py` handlers.
- `fetch/nosniff/parsing-nosniff.window.js`, against wptserve's `nosniff.py`.
  The element files need a page.
- `fetch/content-type/response.window.js`, the `fetch()`, `Request`, and `Response` halves over `resources/content-types.json` (its failure is in Decisions), against wptserve's `content-type.py`.
  The `<iframe>` half needs a page.
- `fetch/security/1xx-response.any.js` (its failure is in Decisions), over `WPTStaticFile` with wptserve's `status()` pipe.
- Against wptserve's own handlers, through `WPTPage(_:server:)`: the `fetch()` subtests of `fetch/api/headers/header-values-normalize.any.js`, `header-values.any.js`, and `header-values-last-event-id.any.js` (their `XMLHttpRequest` subtests are XHR's); `fetch/range/general.any.js` (its `Headers` guard subtests through the header classes); `fetch/api/basic/request-upload.any.js` without its `ReadableStream` subtests; `http-response-code.any.js` and `request-upload-421.any.js`, whose handler counts requests and connections; `status.h2.any.js`, from a page served over HTTP/2; `stream-response.any.js`, `error-after-response.any.js`, and `fetch/api/crashtests/huge-fetch.any.js`, which read a streamed body a chunk at a time; both `fetch/content-disposition/` files, over HTTP/1.1 and HTTP/2; `fetch/content-length/api-and-duplicate-headers.any.js` (its `fetch()` subtest) and `too-long.window.js`; and `fetch/api/credentials/authentication-basic.any.js` and `authentication-redirection.any.js`, whose `Authorization` header the page adds; `ServerAuthenticationTests` answers `authentication.py`'s 401.
- From the top-level `cors/` directory, the files that only call `fetch()`, against wptserve's own `cors/resources/` handlers (`WPTCORSDirectoryTests`, #1485): `cors-safelisted-request-header.any.js` and `access-control-expose-headers-parsing.window.js`.
- The top-level `cors/` pages that use `XMLHttpRequest` and need no frames or script elements, run whole as the `xhr/` files are (`WPTCORSPageTests`, #1701).
  `remote-origin.htm`, `image-tainting-in-cross-origin-iframe.sub.html`, and `preflight-cache-partitioning.sub.window.js` need frames; `script-304.html` needs a script element that fetches.
  `preflight-cache.htm` is not run: its preflight cache entry expires on the wall clock while the page waits on its virtual clock, so it passes or fails by load (#1703).
  The rest use `XMLHttpRequest`, images, or frames (#1445).
- Ported from `fetch/api/headers/` at the header list level (`HeaderListTests`): `headers-combine`, `headers-casing`, `headers-normalize`, `headers-errors`, `header-values`.
  The rest test the JavaScript `Headers` class (guards, iteration, records).
- The `fetch/api/headers/`, `request/`, `response/`, `body/`, and `abort/request.any.js` files that test the classes, the `basic/` files that only `fetch()` same-origin resources (`historical`, `split-byte-order-mark`, `stream-safe-creation`, `text-utf8`, and, replacing their Swift ports, `accept-header`, `header-value-combining`, `header-value-null-byte`, `request-forbidden-headers`, `request-head`, `request-headers-nonascii`, `response-null-body`, `scheme-about`, `scheme-data`), the `redirect/` files that stay same-origin (`redirect-count`, `redirect-empty-location`, `redirect-location`, `redirect-location-escape.tentative`, `redirect-method`, replacing their ports), the `fetch/api/` files that call `fetch()` and were not ported (#1481), and `fetch/content-type/formdata.any.js`, `multipart-malformed.any.js`, and `fetch/range/data.any.js`, run whole through `WPTTestharness` (`WPTFetchClassesTests`, #1034, #1451): in JavaScriptCore, where the bindings' `Headers`, `Request`, and `Response` classes and their bodies (`Blob`, `FormData`, `URLSearchParams`, `ReadableStream`) apply this package's rules (`PageHeaderRules`, a test-side `FetchHeaderRules` over `Header` and `HeaderList`), `WebURL`'s parser (`PageURLs`), `FormEncoding`'s urlencoded and multipart encodings (`PageForms`), and `MIMESniffing`'s "extract a MIME type" (`PageMIMETypes`), and `fetch()` goes to wptserve through a `Fetcher` (`WPTPageFetcher`, #1466).
  The failures need `TextDecoder` (#808), BYOB readers, or `pipeTo()` (#1473); `location` (#1550), which `get-host-info.sub.js` reads, and wptserve's substitutions in it (#1482); `URL` (#975); frames; or a streamed `fetch()` (#1483).
  Every page is `http://web-platform.test:8000`, so an `.https.` or `.h2.` file runs over HTTP/1.1 without TLS.
  `abort/general.any.js` is not run: with `location` it fetches `infinite-slow-response.py` and aborts it, and until a fetch in flight can be aborted (#1483) the page waits on that answer forever.
- The `xhr/` files that need no frames, workers, or XHTML parsing, run whole the same way (`WPTXMLHttpRequestTests`, #1597), through the bindings' `XMLHttpRequest`; a synchronous request goes through `WPTPageFetcher.fetchSynchronously`.
  `access-control-basic-allow-preflight-cache-timeout.any.js` is not run, for the same reason as `cors/preflight-cache.htm` (#1703).
  Two timeout files are not run, since a page's virtual clock stands still while a fetch is pending (#1663).
  The failures need `location` (#1550), `URL` (#975), XML documents (#1659), `FormData` from a form (#1660), the charset rewrite of an author `Content-Type` (#1657), BOM sniffing in decoding (#1658), upload progress totals (#1662), a CORS preflight for upload listeners (#1661), HTTP/2 (#1664), frames, or workers.

- `mixed-content/spec.src.json` and `upgrade-insecure-requests/spec.src.json`, the data the generated `gen/` tests come from, run through `Fetcher` with a `RequestClient` for a top-level `https` page and a fake wptserve (`SecurityFeaturesNetwork`, which connects only when a secure scheme meets a secure port and redirects as `subresource.py` does).
  `WebSecurity` reports the same files from its own model of main fetch, so these are checked but not reported (`Ratchet(isReported: false)`).
  Requests that are "cors" in a browser (`fetch()`, XHR, module scripts) are sent "no-cors" here, as they were while CORS failed closed.
- `mimesniff/mime-types/parsing.any.js`, run whole through `WPTTestharness` with its data files fetched from wptserve (`WPTMIMETypeParsingTests`, #1022), reporting "Loading data…", the "(Blob/File)" subtests, and the "(Request/Response)" subtests whose input is not a header value.
  The "(Blob/File)" subtests that expect a type parsed as a MIME type are upstream errata (#1504): the File API only lowercases a type of printable ASCII, as every shipping engine does, and parsing it is a proposal (w3c/FileAPI#43); each is checked against the File API's type instead, in a JavaScriptCore realm (`PageBlobTypes`).
  `MIMESniffing` ports the other "(Request/Response)" subtests and reports the file's upstream total, so this result's upstream total is its own subtests (the report refuses one below `total`); until #1300 the area counts them twice.

The ratchet runs on ConformanceRunner (`Support/Ratchet.swift`, whose `Ratchet` shadows ConformanceRunner's in this target; a reported file's tests not run here are skipped as `not ported N` up to its upstream total): `Tests/ExpectedFailures/` mirrors upstream paths.
`CONFORMANCE_RATCHET=tighten script/test` drops the cases that pass, and `CONFORMANCE_RATCHET=record` rewrites the lists; check that the diff only removes lines.

`HTTP2Connection` is tested against `HTTP2TestServer`, a fake server that reads the client's frames and header blocks and answers as each test scripts; `HTTPClient` with `FakeALPNConnector`.
Frames are tested against `Tests/Fixtures/HTTP2/server-frames.hex`, split at every byte.
Tests never touch the network: `FixtureNetwork` serves `Tests/Fixtures/Responses/<name>.asis` (wptserve's raw-response format, read by the same HTTP/1.1 parser the real network uses) and runs `WPTRedirect`, and records every request it is sent.
Under `NetworkFrameworkHTTP`, the HTTP/1.1 client (`HTTP1Client`) runs over an `HTTP1Transport`; the tests give it `ScriptedConnector`, a fake server that answers each request with a fixture byte stream from `Tests/Fixtures/HTTP1/`, a few bytes at a time, and counts what it is asked.
`NetworkFrameworkTransport`, the glue to `NWConnection`, is exercised only against wptserve (below).

`script/test` runs the tests beside upstream wptserve (`../../script/wpt-server`, #1003), on ports picked for the run.
`WPTServer` reads them from `WPT_SERVER_CONFIG` and makes a `NetworkFrameworkHTTP(timeout:testServer:)`, whose `TestServerAccess` connects WPT's host names (`web-platform.test`, `not-web-platform.test`, and their subdomains) to 127.0.0.1 and trusts only `tools/certs/cacert.pem` for them.
Tests that need it use `.enabled(if: WPTServer.isAvailable)`: skipped under a plain `swift test`, failing in CI when the server is missing.

## Seams

- **CORS**: a cross-origin request in mode "cors" goes to HTTP fetch, which runs the CORS check (4.10, `Fetcher+CORSCheck.swift`) on every response, redirects included, and returns a CORS filtered response.
  One that needs a CORS-preflight fetch (`needsCORSPreflight`: the use-CORS-preflight flag, or an unsafe request with a method or headers outside the safelist) gets one (4.8, `Fetcher+CORSPreflight.swift`) in HTTP fetch, on every hop, unless the `Fetcher`'s `CORSPreflightCache` (4.9) already allows its method and header names; max-age is capped at two hours, as Chromium does.
  Main fetch step 14 reads `Access-Control-Expose-Headers` into the response's `corsExposedHeaderNames`, which a CORS filtered response shows beyond the safelisted names.
- **HTTP cache**: done through `Fetcher.httpCache`, an `HTTPCachePartition` (`Fetcher+HTTPCache.swift`), when the caller gives one; without one every request is "no-store", as the standard says.
  Partitioning by network partition key is the partition's: `Request.networkPartitionKey` gives the key, and `HTTPCache` keys its entries by it.
  A `StoredResponse` the partition marks `isStaleWhileRevalidate` is served at once to a request with a client in the default mode and validated in a detached task (a 304 freshens it; a new response is stored, its body read to the end); without a client it is validated first.
  Not yet: storing network errors ("negative caching").
- **Cookies**: done in `httpNetworkOrCacheFetch` through `Fetcher.cookieStore`.
  A request is same-site or cross-site against its client's `siteForCookies` (the top-level origin, opaque when `hasCrossSiteAncestor`); without a client it is same-site.
  The user's cookie policy (blocking third-party cookies) is not here.
- **HTTP/2** (RFC 9113): `HTTPClient` sends an `https` request over the endpoint's `HTTP2Connection` when its first connection negotiated `h2` (`HTTP2Sessions`), and through `HTTP1Client` otherwise.
  A connection carries many streams at once within the server's SETTINGS_MAX_CONCURRENT_STREAMS, sends bodies within its flow-control windows, opens its own receive windows (1 MiB per stream, 16 MiB for the connection) only as bodies are read, answers SETTINGS and PING, skips interim responses, drops trailers, and turns malformed responses into stream errors and broken framing or HPACK into GOAWAY.
  A refused request (REFUSED_STREAM, or beyond a GOAWAY), and an idempotent one whose connection failed, is sent once more on a new connection.
  DATA past a receive window is a FLOW_CONTROL_ERROR of the stream or the connection.
  Not done: PRIORITY signals and the Extensible Priorities header, server push (disabled by SETTINGS_ENABLE_PUSH 0), `h2c` (cleartext HTTP/2, which browsers do not use), and extended CONNECT for WebSockets.
- **HSTS**: done through `Fetcher.hstsStore` (`Fetcher+HSTS.swift`): main fetch step 10 upgrades a Known HSTS Host, HTTP-network fetch stores each response's `Strict-Transport-Security` lines, and the `Upgrade-Insecure-Requests` header asks the store's preload list.
  No preload list is bundled (that is `WebSecurity`'s seam).
- **HTTP/3** (RFC 9114), on unless `NetworkFrameworkHTTP(isHTTP3Enabled: false)`: an `https` endpoint whose responses offered `h3` on its own host (`Alt-Svc`, remembered in `AltServices` until `ma` runs out) is tried over QUIC (`NetworkFrameworkQUICSession`, an `NWConnectionGroup` with ALPN `h3`), one `HTTP3Connection` per endpoint; QUIC that does not connect leaves the endpoint to TCP for five minutes, and a refused request goes over TCP.
  Only when the route is direct: an HTTP proxy cannot carry QUIC.
  The connection sends its SETTINGS and a QPACK decoder stream, reads the server's control and QPACK encoder streams (`QPACK` package, dynamic table 4,096 octets, 16 blocked streams), sends each request on its own stream, reads DATA as the body is read, and drops trailers.
  Not done: server push (never allowed), priorities, 0-RTT, extended CONNECT, and datagrams.
- **Service workers**: `serviceWorkersMode` is kept; HTTP fetch step 3 (handle fetch) is not run.
- **Clients and policy containers**: there is no environment settings object.
  `Request.client` (`RequestClient`) carries what fetch reads from one: a request's origin "client" becomes the client's origin, its referrer "client" the client's `creationURL`, and its policy container's referrer policy the client's.
  With no client they are an opaque origin, no referrer, and `policyContainerReferrerPolicy`.
  A document client with an opaque origin sends no referrer, a srcdoc document its `srcdocAncestorURL`, and a worker (`isWindow` false) its creation URL; a `blob:` source is no referrer, as stripping says for local schemes.
  Not done: the client's other parts (its global object, reserved clients, the target browsing context).
- **Content Security Policy, mixed content, upgrade-insecure-requests**: done in `Fetcher+Security.swift` for a request with a client: main fetch steps 4 (report-only violations), 5 (upgrade, and `Upgrade-Insecure-Requests: 1` on every navigation request), 6 (mixed content upgrade), 7 (request blocking, on every redirect), and 20 (response blocking).
  Violations go to the client's `violationReporter` as data; firing events and sending reports are the document layer's.
  The CSP checks that are not Fetch's (inline, navigation, `frame-ancestors`) are the document layer's.
- **Authentication**: a forward proxy's 407 is answered (below).
  A server's 401 is answered (`Fetcher+ServerAuthentication.swift`): HTTP-network-or-cache fetch's `Authorization` step (the authentication entry over the URL, or on an authentication fetch the URL's credentials) and its 401 steps (the `ServerCredentialProvider` prompts, when the request's traversable for user prompts is one).
  The strongest challenge is answered, as for a proxy: Digest, with the entry counting the nonce and a stale nonce answered again without asking, else Basic.
  Negotiate and NTLM are not answered.
- **Fetch metadata**: `Sec-Fetch-Dest`, `-Mode`, `-Site`, and `-User` are set in HTTP-network-or-cache fetch for a potentially trustworthy URL (`Fetcher+FetchMetadata.swift`), on every hop and on preflights.
  Which navigations are browser-initiated or user-activated is the caller's to say; `Request.navigation(to:)` is both.
- **Subresource integrity**: main fetch step 22 (`Fetcher+Integrity.swift`): with integrity metadata, the body is read in full and checked against the strongest hashes (`IntegrityMetadata`, SHA-256, -384, and -512) before the response is handed on; an opaque response, a null body, and a body that does not match are network errors.
  Elements that load with `integrity` (`<script>`, `<link>`) are the document layer's.
- **Opaque-response blocking (ORB)**: done in main fetch on the final response to a "no-cors" `http(s)` request (`Fetcher+OpaqueResponseBlocking.swift`, after annevk/orb), sniffing the first 1,024 bytes with `MIMESniffing` and, at the last step, reading the whole body and asking the `Fetcher`'s `JavaScriptSyntaxChecking` whether it is a script (`ScriptText` decodes it and rules out JSON).
  The no-cors media request state is always "N/A" until media elements exist.
- **Priority, timing info**: not done.
- **Cross-origin resource policy**: HTTP fetch runs the check (`Fetcher+CrossOriginResourcePolicy.swift`) on every response to an opaque-tainted request, redirects included, with the client's `embedderPolicy` (`RequestClient`, "unsafe-none" without a client).
  Not done: the report-only embedder policy and COEP violation reports, and the check's navigation form, which is HTML's.
- **HTTP**: HTTP/1.1, and HTTP/2 for `https` (see below).
  Persistent HTTP/1.1 connections are reused per scheme, host, port, and network partition key (`NetworkPartitionKey`: the site of the client's `topLevelOrigin`; none for a request without a client), one request at a time (no pipelining), at most six open to one endpoint at once; a request that needs another waits in order for one to close.
  Bodies stream as they are read.
  Content codings `gzip`, `deflate`, and `br` are decoded; `zstd` waits for a decoder in the system.
  HTTP/3 is next.
  Proxies: `NetworkFrameworkHTTP(proxySettings:)`, nil for the system's settings read for each request (`ProxySettings.system`, from `CFNetworkCopySystemProxySettings`): `http` through the HTTP proxy, which gets absolute-form targets; `https` tunnelled through the HTTPS proxy with CONNECT; SOCKS for either when its own proxy is not set; direct for the exceptions list, simple host names when excluded, and loopback.
  CONNECT and SOCKS are Network.framework's `ProxyConfiguration`.
  A proxy auto-configuration (PAC) script, from `ProxyAutoConfigURLString` when `ProxyAutoConfigEnable` is on, is fetched once per URL (`ProxyAutoConfigurationScripts`) and asked first (`ProxyAutoConfiguration`); where it does not run or answers nothing usable, the manual proxies apply.
  Not done: WPAD, refreshing a changed script, and running the script off the cooperative pool (#679).
  Proxy authentication: `NetworkFrameworkHTTP(proxyCredentials:)` takes a `ProxyCredentialProvider`; when a forward proxy answers 407 (`AuthenticationChallenge` parses `Proxy-Authenticate`), `HTTP1Client` picks the strongest challenge it answers (Digest with SHA-256, Digest with MD5, then Basic), asks the provider, keeps the answer and the challenge as that proxy's entry (`ProxyAuthentication`), and sends the request again with `Proxy-Authorization`, at most five times; every later request through the proxy carries it (a Digest entry hashes each request with the proxy's nonce and counts it), and the provider is told the first time one gets through.
  A Digest 407 with `stale=true` is answered again with the same credential, without asking.
  Digest (RFC 7616) answers `qop=auth` or no `qop`; rejected for now: `auth-int` (it hashes the body, which streams), the `-sess` algorithms, `userhash`, and `username*` for non-ASCII user names.
  Not done: CONNECT and SOCKS credentials, and Negotiate and NTLM.
- **`blob:` URLs** need a blob URL store: a network error for now.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
