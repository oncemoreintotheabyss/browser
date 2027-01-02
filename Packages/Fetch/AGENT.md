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
  `fetch(updating:)` fetches an `inout` request and leaves it as fetching left it, its referrer determined and its URL list grown by redirects, for a navigation's new document (#2414).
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
- `RequestClient`: what fetch reads from a request's client, made with `init(creationURL:origin:referrerPolicy:cspList:insecureRequestsPolicy:mixedContent:violationReporter:)` (all but the URL default from it): `creationURL` (what a referrer "client" becomes), `origin` (what an origin "client" becomes), `topLevelOrigin` (the top-level document's, defaulting to `origin`; connections are partitioned by its site), `hasCrossSiteAncestor` and `siteForCookies` (HTML's, for `SameSite` cookies), which `setAncestorOrigins(_:)` sets, with the top-level origin and `mixedContent`, for a framed document, `isWindow` and `srcdocAncestorURL` (for the referrer), `referrerPolicy` (the policy container's), `cspList` (`WebSecurity.CSPList`, the policy container's), `insecureRequestsPolicy`, `mixedContent`, `embedderPolicy` (`EmbedderPolicyValue`, the policy container's, "unsafe-none" by default), and `violationReporter`, a `CSPViolationReporter` (`report(_ violation: CSPViolation) async`) that receives every CSP violation main fetch finds.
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
- `Fetcher.establishWebSocketConnection(url:protocols:client:) async throws(NetworkError) -> WebSocketChannel`: the WebSockets standard's "establish a WebSocket connection", a fetch in the WebSocket mode, so main fetch's checks, its headers, and the response's `Set-Cookie` apply as to any request.
  HTTP-network fetch opens the connection for that mode with `HTTPNetwork.openWebSocket(_:)`, whose default is a `WebSocketChannel` to the request's current URL, along the system's proxy settings; a fake network can answer it as any request.
- `WebSocketChannel`: a connection over Network.framework, which does the opening handshake and the framing (`selectedProtocol`, `extensions`, `responseHeaders`, `send(_:)`, `receive() async -> WebSocketChannelEvent`, `close(code:reason:)`).
  Only `Fetcher.establishWebSocketConnection` opens one, so none goes around the proxy settings.
  `WebSocketPayload`: `.text`, `.binary`. `WebSocketChannelEvent`: `.message`, `.closed(code:reason:wasClean:)`, 1005 for a close with no code and 1006 for one without a closing handshake.

For pages, the `PageFetching` library, for whoever connects a script engine to a page:

- `PageFetcher`: `init(fetcher:client:policies:retriesBody:runTask:)`, a page's requests over a `Fetcher` as `ScriptEngineInterface`'s `ResourceFetching`, from the page's `RequestClient` or the frame's document that made each.
  `policies` gives the `DocumentRequestPolicies` of the document that makes a request (its `CSPList` as it is then, and where its violations are reported); without one, a request has the page's client's.
  A synchronous request's violations are reported once it is answered, as the main actor is blocked until then.
  `runTask` runs each answer as one of the page's tasks; `retriesBody` is for a page whose server stalls under load, as a test page's does.
  `cancelAll()` ends the fetches of a page that is closed: none is answered, and their connections close.
- `PageHeaderRules`: Fetch's header rules as `ScriptEngineInterface`'s `FetchHeaderRules`, for a page's `Headers`, `Request`, `Response`, and `fetch()` (#1969).
- `PageWebSockets`: `init(fetcher:client:)`, a document's `WebSocket` connections as `ScriptEngineInterface`'s `WebSocketConnecting`, each with its policy violations reported through its `WebSocket`.
  `closeAll()` closes those of a document that is gone, with 1001.

Test support, the `WPTPageFetching` library, for other packages' test targets only (#1929):

- `WPTServer`: the run's wptserve as `script/wpt-server` describes it (`current`, `isAvailable`, `browserHost`, `alternateHosts`, `ports`), `url(_:subdomain:host:path:)`, and `network(wptFolder:)`, a `NetworkFrameworkHTTP` that reaches it by its host names and trusts the certificate authority in the caller's `Suites/wpt`.
- `WPTPageFetcher`: `init(pageURL:server:wptFolder:javaScriptSyntax:proxyAutoConfiguration:policies:)`, the `ResourceFetching` a `WPTTestharness` page sends its fetches through: a `PageFetcher` whose `Fetcher` reaches wptserve over `UsualPortsNetwork`, which moves each request to the run's port.
  Its `headerReferrerPolicy` is the policy the page's `.headers` file gives it, for `TestharnessPage.run(referrerPolicy:)`.
  Each request goes out from the origin its `ResourceRequest` carries, an iframe's document's own (#2283), or the page's when it carries none; the client stays the page's.
- `WPTServerError`, what they throw.

Consumed: `WebURL` (URLs, origins, the URL setters), `Cookies` (`CookieStore`, `CookieRequest`, `SameSiteStatus`), `WebSecurity` (`CSPList`, `CSPRequest`, `InsecureRequestsPolicy`, `MixedContent`, `HSTSStore`), `MIMESniffing` (`MIMEType`, for "extract a MIME type" and the safelisted `Content-Type`), `HPACK` (HTTP/2 header compression), `Infra` (forgiving-base64, isomorphic decode and encode, ASCII whitespace), `TextEncoding` (decoding a body ORB checks as a script), and `Zstandard` (`ZstandardDecoder`, for `zstd`).
Foundation (`FileManager`), UniformTypeIdentifiers (a file's type), Compression (DEFLATE and Brotli), and Network.framework from the system.

## Conformance

Run `script/bootstrap` once, then `script/test`. web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`, the commit the other packages pin.
`Suites/wpt` holds links to the folders `script/bootstrap` fetches and nothing else, so a page that asks for a file outside them gets a 404: add its folder there.
The tests are two targets: `FetchTests` holds the unit and fixture tests, and `FetchConformanceTests` the ratchets on web-platform-tests, with everything only they need (ConformanceRunner, JavaScriptCoreEngine, WPTTestharness, WPTSubtests, JSParser, Style, and the rest).
`swift test --filter FetchTests` is the fast loop; `script/test` runs both.
What both use (`Fixtures`, `FixtureNetwork`, `HTTP1Feed`, `WPTServer.network()`, and `RecordingNetwork`, which keeps what a real network is sent) is the `FetchTestSupport` target in `Tests/FetchTestSupport/`, which each imports `@testable`.
How many pass is on the conformance site's ["wpt fetch"](https://oncemoreintotheabyss.github.io/browser/spec/networking/wpt-fetch/) and ["wpt referrer-policy"](https://oncemoreintotheabyss.github.io/browser/spec/networking/wpt-referrer-policy/) pages.

- `fetch/data-urls/resources/data-urls.json` and `base64.json`, used as they are, through what `fetch(input)` does (the `Request` constructor's URL parsing and refusal of credentials, then fetch in "cors" mode).
- The generated `referrer-policy` files whose scenarios run in the top-level document (`gen/top.http-rp`, `gen/top.meta`, `gen/req.attr`, `gen/req.rel-noref`, and the `4K`, `4K-1`, and `4K+1` variants' `top.*`), one ratchet per file (`WPTReferrerPolicyGeneratedTests`): each file's `TestCase([...])` scenarios read with HTMLParser's tokenizer and JSParser, its policy from its `.headers` or `<meta name=referrer>`, and each scenario run at the request level (`ReferrerPolicyScenarioRun`) against wptserve, its `Referer` checked as upstream's `checkResult` does.
- The generated `referrer-policy` files whose scenarios send a `fetch()`, an `XMLHttpRequest`, a `script` element's request, a nested iframe's navigation, or a link's navigation of a nested iframe (#2449) from an iframe or a srcdoc document (`gen/iframe.*`, `gen/srcdoc*`), run whole through `WPTTestharness` (`WPTReferrerPolicyFrameTests`, #1040): each frame's document is the client of its requests, with its own referrer policy (#2411), and its `document.referrer` is the referrer its navigation went out with (#2414).
- The hand-written `referrer-policy/generic/` pages, run whole the same way with their Content Security Policies enforced (`WPTReferrerPolicyGenericTests`, #1041), but for those that need a refresh or history traversal (#4287) or a worker (#4288).
  A srcdoc document under a page inherits the page's policy, from its `.headers` file or its `<meta name="referrer">` (#2413).
  The `img-tag` files run too (#2486): `image.py` writes the request's headers into the image's pixels, which the page reads back through a 2D canvas.
  So do the SVG and MathML link files (#2820), whose links a script clicks with a `MouseEvent`; the worker files do not run.
- `fetch/content-length/parsing.window.js`, over `resources/content-lengths.json`: each response is written as `content-length.py` writes it and read by `HTTP1ResponseParser`.
- Ported from `fetch/h1-parsing/`, the subtests that only call `fetch()`, each response read by `HTTP1ResponseParser` as the server writes it: `h1-parsing.tentative.html` (its failures are in Decisions), `lone-cr.window.js`, `status-code.window.js`, `resources-with-0x00-in-header.window.js`.
  The frame, script, and image subtests need a page.
- Ported from `fetch/cross-origin-resource-policy/`, the files that only call `fetch()`: `fetch.any.js`, `fetch.https.any.js`, `syntax.any.js`, `scheme-restriction.any.js`, against wptserve's `hello.py` and `redirect.py`.
- Ported from `fetch/metadata/`, the files that only call `fetch()`, from an `https` page: `fetch.https.sub.any.js`, `trailing-dot.https.sub.any.js`, `fetch-preflight.https.sub.any.js`, against wptserve's `echo-as-json.py`.
  Each `promise_test` counts with the four `test`s it adds, one per header, as in a browser.
- The generated `fetch/metadata/generated/fetch.sub.html` and `fetch.https.sub.html`, against wptserve (`WPTFetchMetadataGeneratedTests`): each `promise_test` read from the page's script with JSParser (`FetchMetadataPromiseTest`: the origins `makeRequestURL` goes through, the `init`, and the header assertions), sent through `redirect.py` to `record-headers.py`, and its recorded headers fetched and checked.
  The other generated files load through elements, frames, navigations, and workers (#1036).
  `Sec-Fetch-Storage-Access` is not sent (#1213).
- Ported from `fetch/content-encoding/`, the files that only call `fetch()`: `gzip/`, `br/`, `zstd/`.
  wptserve serves the compressed files and runs the `bad-*-body.py` handlers.
- `fetch/nosniff/parsing-nosniff.window.js`, against wptserve's `nosniff.py`.
  The element files need a page.
- `fetch/content-type/response.window.js`, the `fetch()`, `Request`, and `Response` halves over `resources/content-types.json` (its failure is in Decisions), against wptserve's `content-type.py`.
  The `<iframe>` half needs a page.
- `fetch/security/1xx-response.any.js` (its failure is in Decisions), against wptserve and its `status()` pipe.
- Against wptserve's own handlers, through `WPTPage(_:server:)`: `fetch/range/general.any.js` (its `Headers` guard subtests through the header classes); `fetch/api/basic/stream-response.any.js`, `error-after-response.any.js`, and `fetch/api/crashtests/huge-fetch.any.js`, which read a streamed body a chunk at a time; both `fetch/content-disposition/` files, over HTTP/1.1 and HTTP/2; and `fetch/content-length/api-and-duplicate-headers.any.js` (its `fetch()` subtest) and `too-long.window.js`.
- The top-level `cors/` pages that use `XMLHttpRequest` or `fetch()` and need no script elements, run whole as the `xhr/` files are (`WPTCORSPageTests`, #1701, #1485), `remote-origin.htm` with its cross-origin frame and `script-304.html` with its frame's scripts.
  `image-tainting-in-cross-origin-iframe.sub.html` needs images, and `preflight-cache-partitioning.sub.window.js` popups; `script-304.html` needs a script element that fetches.
  `preflight-cache.htm` is not run: its preflight cache entry expires on the wall clock while the page waits on its virtual clock, so it passes or fails by load (#1703).
  The rest use `XMLHttpRequest`, images, or frames (#1445).
- Ported from `fetch/api/headers/` at the header list level (`HeaderListTests`): `headers-combine`, `headers-casing`, `headers-normalize`, `headers-errors`, `header-values`.
  The rest test the JavaScript `Headers` class (guards, iteration, records).
- The `fetch/api/headers/`, `request/`, `response/`, `body/`, and `abort/request.any.js` files that test the classes, the `fetch/api/` files that call `fetch()` (#1481; they replaced the Swift ports of `basic/`, `cors/`, `credentials/`, `redirect/`, and `headers/header-values*`, whose page runs pass at least as many subtests), and `fetch/content-type/formdata.any.js`, `multipart-malformed.any.js`, and `fetch/range/data.any.js`, and the pages that need only iframes (#2349: `api/cors/sandboxed-iframe.html`, `cross-origin-resource-policy/iframe-loads.html`, `data-urls/navigate.window.js`; #2407: `metadata/generated/element-iframe*.sub.html`) or the script elements a script inserts (#2377: `api/basic/block-mime-as-script.html`, `content-type/script.window.js`, `corb/script-*`, `cross-origin-resource-policy/script-loads.html`, `metadata/generated/element-script*.sub.html` (#2387; their module cases fail until module scripts run, #473), `nosniff/script.html`, `redirects/data.window.js`, `stale-while-revalidate/stale-script.html`), or the images an `img` element fetches (#2423: `metadata/generated/element-img*.sub.html`, `element-picture*.sub.html`; #2434: `element-input-image*.sub.html`, `corb/img-mime-types-coverage.tentative.sub.html`, `cross-origin-resource-policy/image-loads.html`, `security/dangling-markup/dangling-markup-mitigation.tentative.html`; #2465, decoded by `Images` (`PageImages`): `nosniff/image.html`, `orb/tentative/compressed-image-sniffing.sub.html`, `orb/tentative/img-mime-types-coverage.tentative.sub.html`, `stale-while-revalidate/stale-image.html`), or the media a `video` or `audio` element fetches (#2479: `metadata/generated/element-video*.sub.html`, `element-audio*.sub.html`), or the resources a `link` element links to (#2629: `metadata/generated/element-link-icon*.sub.html`, `element-link-prefetch*.sub.html`; #2631: `metadata/preload.https.sub.html`, `style.https.sub.html`, `redirect/`), or windows that `window.open()` opens (#2438: `metadata/generated/window-location*.sub.html`, `metadata/navigation.https.sub.html`, `metadata/window-open.https.sub.html`; #2444, whose links are clicked: `metadata/generated/element-a*.sub.html`, `element-area*.sub.html`, `http-cache/split-cache.html`, `security/dangling-markup/dangling-markup-mitigation-allowed-apis.https.html`; #2446, whose forms are submitted into one: `metadata/generated/form-submission*.sub.html`), run whole through `WPTTestharness` (`WPTFetchClassesTests`, #1034, #1451): in JavaScriptCore, where the bindings' `Headers`, `Request`, and `Response` classes and their bodies (`Blob`, `FormData`, `URLSearchParams`, `ReadableStream`) apply this package's rules (`PageHeaderRules`, a test-side `FetchHeaderRules` over `Header` and `HeaderList`), `WebURL`'s parser (`PageURLs`), `FormEncoding`'s urlencoded and multipart encodings (`PageForms`), and `MIMESniffing`'s "extract a MIME type" (`PageMIMETypes`), and `fetch()` goes to wptserve through a `Fetcher` (`WPTPageFetcher`, #1466).
  So do the pages that test a cross-origin script in the markup (#4066): `corb/script-js-mislabeled-as-html*.sub.html` and `orb/tentative/script-*.sub.html`, of which the UTF-16 one fails until ORB knows the element's charset (#4109).
  `orb/tentative/status.sub.html` would pass only because something is missing, so it is not run: it wants `error` from a `video`, as every media load gives.
  Each page's `Fetcher` keeps its cookies in an `InMemoryCookieStore` of its own, which the page's `document.cookie` reads and writes.
- `fetch/content-length/content-length.html` and `fetch/metadata/navigation.https.sub.html`, run whole the same way with their own documents fetched from wptserve too, since that response, or the headers of the request for it, are what they test (`WPTOwnDocumentTests`, #4048).
- The `content-security-policy/` pages that need a redirect, a handler's response, or a `blob:` URL's, run whole the same way with their policies enforced (`WPTContentSecurityPolicyTests`, #3906) and reported in WebSecurity's "wpt content-security-policy" row: WebSecurity cannot depend on Fetch.
  `WPTPageRun(path:enforcesPolicies:)` runs a page so: `Fetcher` checks each document's requests, and WebSecurity's `WPTPagePolicies` checks the rest, a `script` element's request among them, as only it has the element's nonce (`FetchedPagePolicies`).
  So a script's redirect is not checked.
  `frame-src-redirect.html` fails on which URL a violation names (#4243), and half of `304-response-should-update-csp.sub.html` for want of an HTTP cache (#4049).
- The `cookies/samesite/`, `origin-bound-cookies/`, `partitioned-cookies/`, `schemeful-same-site/`, and `third-party-cookies/` pages, run whole the same way (`WPTCookiePageTests`, #2623, #2624, #2625) and reported in Cookies' "wpt cookies" row: Cookies cannot depend on Fetch.
  The `samesite/` failures are about which document a navigation goes out from: a window's own `location` navigations and reloads go out from its parent's or opener's (#4208), a frame's navigation does not name its document's origin (#4216), and `iframe.sandbox` set by a script does nothing (#4011).
  A script test's `// META: pac=` file is fetched from wptserve and given to the page's `Fetcher` (`WPTPageFetcher(proxyAutoConfiguration:)`), so `request-bad-port.any.js` reaches wptserve as its proxy; a forward proxy on a test server's host name connects to 127.0.0.1 like its other endpoints.
  The `fetch/api/` failures need streamed request bodies (#3503), compression dictionaries (#2634), workers, the Cache API, or `MediaSource`; the cases where every browser and the standard disagree with the test are upstream errata (#3504).
  A page's `Referrer-Policy` and `Content-Security-Policy` come from the `.headers` file beside it (`WPTPageHeaders`), as its client's referrer policy and CSP list; a `<meta name="referrer">` in its markup (`WPTPageMetaReferrer`, read with HTMLParser's tokenizer) replaces the header's policy.
  A page's URLs resolve against its document base URL, its first `base` element's, as HTMLElements computes it (`PageBaseURLs`, #3132).
  A request whose `ResourceClient` is a frame's document has that document as its client instead (#2411): its URL, origin, srcdoc ancestor, and referrer policy, with the page's other policies.
  A top-level navigation that names no client is the page's own, which goes out as the browser's (`Request.navigation(to:)`, #4128).
  Not run: the `.html` pages that need workers, service workers, images, or style sheets, and `idlharness.https.any.js` (WebIDL's).
  A page is served from `http://web-platform.test:8000`, an `.https.` page from `https://web-platform.test:8443`, and an `.h2.` page over HTTP/2 from `https://web-platform.test:9000` (`WPTPageRun.origin`).
  `fetch()` streams: `PageFetcher.fetchStreaming` answers with the head, reads the body ahead of the page into a buffer of up to 1 MB (`PageResponseBody`), as a browser's network layer does, so a body the page never reads still frees its connection, and an abort cancels the fetch or its body, closing the connection (#1911).
  An opaque response's internal body is read the same way, hidden from the page, so its connection stays open until the page aborts the request (#2162).
  A request with a destination, an element's, is the page's own: its answer carries an opaque response's internal status, headers, and body, which a `script` element decodes and runs, as HTML does; `fetch()` and `XMLHttpRequest`, whose destination is empty, never see it (#2383).
- `url/idlharness.any.js`, run whole the same way (`WPTURLPageTests`, #1608) and reported in the "wpt url" row: it fetches its IDL from wptserve, and WebURL, which runs the rest of `url/`, cannot depend on Fetch (a test target in WebURL that does links WebURL twice).
  Its failures are the bindings' members not being enumerable (#1963).
- `url/failure.html`, run whole the same way (`WPTURLFailureTests`, #2040), reporting only its `XHR: <input> should throw`, `sendBeacon(): …`, `window.open(): …` (#2121), and `Location's href: …` (#2360) subtests in the "wpt url" row, with their own upstream total; WebURL reports the constructor-base and `href` subtests.
- The `xhr/` files that need no popups, workers, or XHTML parsing, run whole the same way (`WPTXMLHttpRequestTests`, #1597), through the bindings' `XMLHttpRequest`; a synchronous request goes through `PageFetcher.fetchSynchronously`, which blocks the main thread and so gives up as a network error after 60 seconds without an answer, rather than stalling every page in the process (#2439).
  `access-control-basic-allow-preflight-cache-timeout.any.js` is not run, for the same reason as `cors/preflight-cache.htm` (#1703).
  The failures need `location` (#1550), `URL` (#975), XML documents (#1659), form submission's navigation (#2294), the charset rewrite of an author `Content-Type` (#1657), BOM sniffing in decoding (#1658), upload progress totals (#1662), a CORS preflight for upload listeners (#1661), a timer more than a few milliseconds off firing while a fetch waits (#1663), frames, or workers.
- The `FileAPI/` and `streams/` files that test a body's types (`Blob`, `File`, `FileReader`, `ReadableStream`, `WritableStream`, `TransformStream`, `pipeTo()`) and need no frames, workers, or transfers, run whole the same way (`WPTFileAPITests`, `WPTStreamsTests`, #1474), reported as "wpt FileAPI" and "wpt streams".
  The bindings have byte streams with BYOB readers (#1473) and the queuing strategy classes (#1981).
  The `streams/` pages that use a second window's streams run too (#3494); `callback-incumbent.html` fails because JavaScriptCore does not say which realm called a function.
- The `subresource-integrity/` files that check responses through `fetch()` and the `<script>` elements a script inserts run whole the same way (`WPTSubresourceIntegrityTests`, #2116, #2369), reported as "wpt subresource-integrity"; those that need WebCrypto (`authority.https`) or CSP are not run.
  `subresource-integrity.html` runs too (#2487), its inserted `link` stylesheets loading or failing (#2493); the style cases that expect a sheet to load fail until a page applies it (#2504).
- The `beacon/` files run whole the same way (`WPTBeaconTests`, #2123), reported as "wpt beacon", through the bindings' `navigator.sendBeacon()`.
- The `fetch/fetch-later/` files run whole the same way (`WPTFetchLaterTests`, #2633), through the bindings' `fetchLater()`; those that put a page in the back/forward cache through `RemoteContextHelper` (`activate-after`, `send-on-deactivate*`), the permissions-policy files, and the worker file are not run.
  The iframe quota failures wait on #2799, the non-trustworthy URL and secure context ones on #2798, the CSP violation event ones on #671, and the `javascript:` popups on #2804.
- The `eventsource/` `.any.js` and `.window.js` files run whole the same way (`WPTEventSourceTests`, #2061), reported as "wpt eventsource", through the bindings' `EventSource`.
- The `websockets/` pages run whole the same way (`WPTWebSocketsTests`, #3300), reported as "wpt websockets", their `WebSocket`s connecting to wptserve's `ws:` server (`wss:` for an `.https.` page) through `WPTPageFetcher.webSockets`.
  Each runs once, with no query, so its `?wss` and `?wpt_flags=h2` variants do not run (#4262); nor do the pages that need workers, the back/forward cache, or `WebSocketStream` (#4263).
  The files in its worker folders that start a worker are not run.
- `mixed-content/spec.src.json` and `upgrade-insecure-requests/spec.src.json`, the data the generated `gen/` tests come from, run through `Fetcher` with a `RequestClient` for a top-level `https` page and a fake wptserve (`SecurityFeaturesNetwork`, which connects only when a secure scheme meets a secure port and redirects as `subresource.py` does).
  `WebSecurity` reports the same files from its own model of main fetch, so these are checked but not reported (`Ratchet(isReported: false)`).
  Requests that are "cors" in a browser (`fetch()`, XHR, module scripts) are sent "no-cors" here, as they were while CORS failed closed.
- `fetch/corb/` runs against opaque response blocking, which replaces CORB, so the cases ORB decides the other way are upstream errata (#3505).
  The `image/svg+xml` cases of `script-resource-with-json-parser-breaker.tentative.sub.html` stay expected failures, though browsers pass them: the page does not escape the `+`, so the response's `Content-Type` is `image/svg xml`, which is no MIME type, and ORB allows a response without one.
- `mimesniff/mime-types/parsing.any.js`, run whole through `WPTTestharness` with its data files fetched from wptserve (`WPTMIMETypeParsingTests`, #1022), reporting "Loading data…", the "(Blob/File)" subtests, and the "(Request/Response)" subtests whose input is not a header value.
- `mimesniff/sniffing/mislabeled-binary-resource.tentative.window.js`, run whole the same way (`WPTMislabeledBinaryTests`, #1632), reporting only its `fetch()` subtest, which checks that a binary resource served as `text/plain` keeps that `Content-Type`; MIMESniffing reports its navigation subtests.
  The "(Blob/File)" subtests that expect a type parsed as a MIME type are upstream errata (#1504): the File API only lowercases a type of printable ASCII, as every shipping engine does, and parsing it is a proposal (w3c/FileAPI#43); each is checked against the File API's type instead, in a JavaScriptCore realm (`PageBlobTypes`).
  `MIMESniffing` ports the other "(Request/Response)" subtests and reports the file's upstream total, so this result's upstream total is its own subtests (the report refuses one below `total`); until #1300 the area counts them twice.

The ratchet runs on ConformanceRunner (`Support/Ratchet.swift`, whose `Ratchet` shadows ConformanceRunner's in this target; a reported file's tests not run here are skipped as `not ported N` up to its upstream total): `Tests/ExpectedFailures/` mirrors upstream paths.
`CONFORMANCE_RATCHET=tighten script/test` drops the cases that pass, and `CONFORMANCE_RATCHET=record` rewrites the lists; check that the diff only removes lines.
A page run whose subtest fails without being listed runs once more, and a subtest that then passes passes with a `Flaky:` warning (`WPTPageRun`, #2014).
The second run takes every one of `WPTPageSlots`' slots, so no other page of the run loads wptserve meanwhile (#3054).
The suites that run pages share one generous time limit, `WPTPageSlots.suiteTimeLimit`, since Swift Testing's limit counts a page's wait for a slot.

`HTTP2Connection` is tested against `HTTP2TestServer`, a fake server that reads the client's frames and header blocks and answers as each test scripts; `HTTPClient` with `FakeALPNConnector`.
Frames are tested against `Tests/Fixtures/HTTP2/server-frames.hex`, split at every byte.
Tests reach no server but the run's own wptserve and loopback ones. `FixtureNetwork` serves `Tests/Fixtures/Responses/<name>.asis` (wptserve's raw-response format, read by the same HTTP/1.1 parser the real network uses), and records every request it is sent.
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
- **Subresource integrity**: main fetch step 22 (`Fetcher+Integrity.swift`): with integrity metadata, the body is read in full and checked against the strongest hashes (WebSecurity's `IntegrityMetadata`, SHA-256, -384, and -512) before the response is handed on; an opaque response, a null body, and a body that does not match are network errors.
  After it, the tentative `Unencoded-Digest` check (`Fetcher+UnencodedDigest.swift`): a response whose header's `sha-256` or `sha-512` digest does not match its decoded body is a network error, with or without integrity metadata.
  Then the tentative signature-based SRI (#2171, `Fetcher+Signatures.swift`): when the request has integrity metadata or the response an `Unencoded-Digest`, every signature in SRI's profile that the response's `Signature-Input` gives must verify with its Ed25519 `keyid` over its RFC 9421 signature base (`ResponseSignatures`, `SignatureBase`), and when the metadata names `ed25519-` keys, one of them must have signed it; HTTP-network-or-cache fetch asks for those keys in `Accept-Signature` (see Decisions).
  Elements that load with `integrity` (`<script>`, `<link>`) are the document layer's.
- **Opaque-response blocking (ORB)**: done in main fetch on the final response to a "no-cors" `http(s)` request (`Fetcher+OpaqueResponseBlocking.swift`, after annevk/orb), sniffing the first 1,024 bytes with `MIMESniffing` and, at the last step, reading the whole body and asking the `Fetcher`'s `JavaScriptSyntaxChecking` whether it is a script (`ScriptText` decodes it and rules out JSON).
  A streamed body with no `Content-Length` that goes on past those 1,024 bytes is judged by them alone, so one that never ends does not hold the fetch (Decisions).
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
  A WebSocket takes the route of a request to the same server, with the HTTP proxy asked for a tunnel; it is never opened around a proxy that refuses.
  A proxy auto-configuration (PAC) script, from `ProxyAutoConfigURLString` when `ProxyAutoConfigEnable` is on, is fetched once per URL (`ProxyAutoConfigurationScripts`) and asked first (`ProxyAutoConfiguration`); where it does not run or answers nothing usable, the manual proxies apply.
  Not done: WPAD, refreshing a changed script, and running the script off the cooperative pool (#679).
  Proxy authentication: `NetworkFrameworkHTTP(proxyCredentials:)` takes a `ProxyCredentialProvider`; when a forward proxy answers 407 (`AuthenticationChallenge` parses `Proxy-Authenticate`), `HTTP1Client` picks the strongest challenge it answers (Digest with SHA-256, Digest with MD5, then Basic), asks the provider, keeps the answer and the challenge as that proxy's entry (`ProxyAuthentication`), and sends the request again with `Proxy-Authorization`, at most five times; every later request through the proxy carries it (a Digest entry hashes each request with the proxy's nonce and counts it), and the provider is told the first time one gets through.
  A Digest 407 with `stale=true` is answered again with the same credential, without asking.
  Digest (RFC 7616) answers `qop=auth` or no `qop`; rejected for now: `auth-int` (it hashes the body, which streams), the `-sess` algorithms, `userhash`, and `username*` for non-ASCII user names.
  Not done: CONNECT and SOCKS credentials, and Negotiate and NTLM.
- **`blob:` URLs** are fetched from the request's `blobURLEntry`, which whoever parsed the URL resolves against its blob URL store and sets (`WebURL` cannot carry the entry): a `GET` reads the whole blob, or the one range a `Range` header asks for (206); no entry, another method, or a range it cannot satisfy is a network error.
  A page's `ResourceRequest` carries the entry its realm's store resolved (#2076), which `PageFetcher` hands over.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
