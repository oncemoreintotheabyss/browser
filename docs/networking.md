# Networking

URLs, fetching, MIME types, cookies, the HTTP cache, and web security. Packages: `WebURL`, `Fetch`, `MIMESniffing`, `Cookies`, `HTTPCache`, `WebSecurity`. Encoding is covered under [HTML](html.md). Back to [the system map](SYSTEM.md).

## What works

- **URLs.** `WebURL` implements the WHATWG URL standard: parsing with base URLs, hosts (IDNA through the system ICU, IPv4, IPv6), percent-encoding, serialization, origins, and the URL interface's setters. Foundation's `URL` matched the standard on only 399 of WPT's 915 cases, which is why the package exists. The `URLPattern` package has the URL Pattern Standard's `URLPattern` as a Swift value, canonicalizing components with `WebURL`'s parser: patterns from a string or per component, normalized pattern strings, and `exec` and `test`, with the regular expressions run by the repo's ECMAScript engine, `JSRegExp`, and the proposed `compareComponent` and `generate`, which follow Chromium until they are standardized. `FormEncoding` has the standard's `application/x-www-form-urlencoded` parser and serializer and `URLSearchParams` as a Swift value. The JavaScript bindings' `URL` class parses and sets its attributes with `WebURL`, and its `searchParams`, a `URLSearchParams` that keeps the URL's query in step, and form bodies use `FormEncoding`, and their `blob()` and `formData()` use `MIMESniffing`'s MIME type extraction, through `DocumentHost` seams rather than copies of their own.
- **Fetch.** The Fetch standard's request and response model, main fetch, HTTP fetch with its own redirect handling, CORS with the CORS-preflight fetch and its cache, the cross-origin resource policy check, opaque-response blocking (ORB) for "no-cors" responses, fetch metadata (`Sec-Fetch-*`) headers, subresource integrity, `data:`, `about:blank`, and `file:` URLs, referrer policy, cookies, HTTP authentication with Basic and Digest (a 401 prompts through a credential provider the browser gives it, and what gets through is kept for the realm's paths), Content Security Policy, mixed content, and upgrade-insecure-requests (through `WebSecurity`, for a request whose client is given), HSTS (when given a store), and network errors with a reason. It has its own HTTP/1.1, HTTP/2, and HTTP/3 client on Apple's Network framework, HTTP/2 when an `https` server chooses it by ALPN and HTTP/3 over QUIC when a server offers it with `Alt-Svc`, with HPACK and QPACK in packages of their own: RFC 9112's framing with its limits, persistent connections reused per origin and partitioned by top-level site, at most six open to each at once (an idempotent request is retried once when a reused connection turns out to be closed), bodies streamed only as fast as they are read, and `gzip`, `deflate`, and `br` decoded with Apple's Compression framework. Everything above the socket is tested against recorded byte streams, split at every byte. The HTTP cache plugs in through `HTTPCachePartition`, honoring the request's cache mode. It has loaded example.com, danluu.com, and `http://info.cern.ch` in the browser.
- **MIME types.** One shared MIME type and the MIME Sniffing standard's algorithms, used by the loader and image decoding.
- **Cookies.** The current cookie draft (RFC 6265bis, draft 22): parsing, storage with the public suffix list, `SameSite`, prefixes, and the Cookie header, in memory or on SQLite. Fetch sends and stores cookies through it when it is given a store, and treats a request redirected through another site as cross-site, as Safari does and the draft does not.
- **HTTP cache.** `HTTPCache` is a private cache per RFC 9111 for Fetch: what may be stored, `Vary`, `No-Vary-Search`, freshness and age, validation with 304s, invalidation, ranges, and a partition per top-level site and per whether credentials are included, in memory or on disk, with a clock passed in. The app gives the Swift engine one on disk.
- **Structured fields.** `WebSecurity` has a parser for HTTP Structured Field Values (RFC 9651).
- **Content Security Policy.** `WebSecurity` parses CSP Level 3 policies from headers and `<meta>` and answers the spec's checks: requests and redirects, responses, inline scripts, styles, and attributes (nonces, hashes, `'strict-dynamic'`, `'unsafe-hashes'`), `javascript:` URLs, form submissions, `frame-ancestors` (and HTML's `X-Frame-Options`), `base-uri`, and `eval` and WebAssembly. It also answers CSP Embedded Enforcement: whether an iframe's `csp` attribute is valid, the `Sec-Required-CSP` value to send, and whether a response's policies or `Allow-CSP-From` let it load, which its WPT `embedded-enforcement/` pages test without a document. Violations come back as data. Fetch calls its request and response checks for a request with a client, and the Swift engine gives each document's subresource requests one, from its response headers and its head's `<meta>` policies. The engine runs the inline checks for scripts, `style` elements, and `style` attributes, and `base-uri` for `<base href>`; not yet the navigation checks. `Packages/WebSecurity/AGENT.md` says where they must.
- **Mixed content and secure contexts.** `WebSecurity` decides which origins and URLs are potentially trustworthy, which environments are secure contexts, which requests mixed content upgrades or blocks, and what `upgrade-insecure-requests` upgrades. Fetch calls it in main fetch. The Swift engine aborts a download started from a secure page and fetched over an insecure connection, as section 5.2 asks.
- **HSTS.** `WebSecurity` parses `Strict-Transport-Security` (RFC 6797), keeps Known HSTS Hosts in memory or on SQLite with a clock passed in, matches subdomains, and upgrades `http` URLs. A browser-supplied preload list plugs in; none is bundled. Fetch stores and applies it when given a store; the app does not give it one yet.
- **Permissions Policy.** `WebSecurity` parses `Permissions-Policy` (on the structured field parser) and `<iframe allow>`, inherits policies into frames, and answers whether a feature is enabled in a document for an origin, with violation reports as data. It also answers what `document.permissionsPolicy` and `iframe.permissionsPolicy` report, which features an `<iframe>`'s attributes would leave disabled (potential-violation reports), and whether a request may use a feature. Its registry holds seven features so far. Not yet called by documents.

## Conformance

These suites run:

- WPT `url/` (all files), its URLSearchParams files (run whole in JavaScriptCore), and the `urlpattern/` files that run.
- WPT MIME types, data URLs, and nosniff parsing.
- WPT referrer policy: the generated files run from the top-level document, and those that send a `fetch()`, an `XMLHttpRequest`, a `script` element's request, a nested iframe's navigation, or a link's navigation of a nested iframe from an iframe or a srcdoc document, run whole against wptserve. Nested `img`, SVG and MathML link, and worker requests do not run yet.
- WPT Fetch: redirect mode and the other redirect files, CORS, credentials (cookies), basic fetch (ported files), content encoding, response Content-Type, 1xx responses, and HTTP/1.1 parsing.
- WPT mixed content and upgrade-insecure-requests: their generated files, from the top-level document and from the frames, srcdoc documents, and workers they nest, through `WebSecurity`'s model of main fetch; `Fetch` runs the same scenarios from their `spec.src.json` data.
- WPT CSP generated files, and the hand-written pages other than those about styles, workers, and `eval()`, run whole in JavaScriptCore under the policies of the headers served with them and of their `<meta>` elements, their scripts, event handler attributes, and requests checked.
- WPT X-Frame-Options (ported).
- WPT XMLHttpRequest: the `xhr/` files that need no workers, popups, or XHTML, through the JavaScript bindings' `XMLHttpRequest` over Fetch; a page's iframes load their documents from wptserve.
- WPT CORS: the top-level `cors/` pages that use `XMLHttpRequest` and need no frames, the same way.
- WPT File API and Streams: the `FileAPI/` `Blob` and `File` files and the `streams/` readable, writable, byte-stream, transform-stream, queuing-strategy, and piping files that need no workers or popups, the same way, through the bindings' `Blob`, `File`, `ReadableStream`, `WritableStream`, and `TransformStream`; `blob:` URLs come from the bindings' blob URL store, and Fetch reads the blob a request carries.
- WPT EventSource: the `eventsource/` window files, through the bindings' `EventSource`, except one whose stream never ends.
- WPT WebSockets: the `websockets/` window pages over `ws:`, except those that need the back/forward cache or `WebSocketStream`.
- The http-state cookie parser corpus.
- WPT `cookiestore/` files that run in a window, pages included, in JavaScriptCore over `Cookies`; change events, service workers, `document.cookie`, and a frame's own creation URL and origin are not there yet (a frame shares its page's `cookieStore`).
- HTTP caching tests (browser).

How many pass is on the conformance site's [networking page](https://oncemoreintotheabyss.github.io/spec/networking/) and, for URLs, its [URL page](https://oncemoreintotheabyss.github.io/spec/url/).

The URLSearchParams files run whole, through the JavaScript bindings' `URLSearchParams`, `URL`, `Request`, and `Response`. The URL failures come from the system's ICU; the redirect failures are where Fetch sends `Origin` on a same-origin `POST`, as the standard says; the CORS failure is where the default `Accept` counts toward the safelist's 1,024 bytes, as the standard says; the HTTP/1.1 parsing failures are where the tentative tests call a colon in a reason phrase or a field value an error, and where one response is expected both to fail and to succeed, and RFC 9112 is followed instead; the Content-Type failure is a test whose server and data disagree; the 1xx failure wants a 101 returned, which the standard still discusses. The http-state cases that expect RFC 6265 where the draft changed it are upstream errata, checked against the draft, and so are the three WPT cookie control-character cases that no shipping engine passes (a bare LF in `Set-Cookie`, a tab after `Secure` on an `http` page). A few caching failures are of required behavior (where a browser cannot give the 504 the suite expects of a proxy, and where Fetch hides `Set-Cookie` as browsers do); the rest are optional or exploratory.

## What does not work yet

- Proxy auto-discovery (WPAD).
- Proxy authentication works for HTTP proxies that ask for Basic or Digest credentials; CONNECT and SOCKS proxies get no credentials, and Negotiate and NTLM are not answered.
- Server authentication answers Basic only, and remembers credentials per origin rather than per realm and path.
- An HSTS preload list, service workers.
- `XMLHttpRequest` has no XML document responses, and no timeouts in the test pages' virtual clock.
- `URLPattern` is not exposed to scripts yet, and its regular expressions follow ICU where ICU and ECMAScript differ (an optional group that matches the empty string, some syntax ECMAScript rejects).
- Navigations carry no client, so CSP's navigation checks do not run, and violations are not reported.

## Decisions worth knowing

- **Fetch writes its own HTTP/1.1 on Network.framework** rather than using URLSession. App Transport Security blocks plain `http` through URLSession in the sandboxed app, and owning the connection lets Fetch follow its standard for redirects, cookies, and caching.
- **The HTTP cache is split along the specifications.** The Fetch standard's part (cache modes, conditional requests, using a 304) is in `Fetch`; RFC 9111's part (storing, freshness, `Vary`) is in `HTTPCache`, behind a protocol, so Fetch does not depend on it.
- **The cookie draft, not the RFC.** RFC 6265bis is still a draft, but it is what browsers implement.
- **The public suffix list is bundled**, updated by a script from a pinned upstream commit.

## Read more

- `Packages/WebURL/AGENT.md`, `Packages/Fetch/AGENT.md`, `Packages/MIMESniffing/AGENT.md`, `Packages/Cookies/AGENT.md`, `Packages/HTTPCache/AGENT.md`, `Packages/WebSecurity/AGENT.md`
- Issues 13, 223, 247, 262, 269
