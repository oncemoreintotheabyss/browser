# Networking

URLs, fetching, MIME types, cookies, and web security. Packages: `WebURL`, `Fetch`, `MIMESniffing`, `Cookies`, `WebSecurity`. Encoding is covered under [HTML](html.md). Back to [the system map](SYSTEM.md).

## What works

- **URLs.** `WebURL` implements the WHATWG URL standard: parsing with base URLs, hosts (IDNA through the system ICU, IPv4, IPv6), percent-encoding, serialization, origins, and the URL interface's setters. Foundation's `URL` matched the standard on only 399 of WPT's 915 cases, which is why the package exists.
- **Fetch.** The Fetch standard's request and response model, main fetch, HTTP fetch with its own redirect handling, `data:`, `about:blank`, and `file:` URLs, referrer policy, and network errors with a reason. It has its own HTTP/1.1 client on Apple's Network framework. It has loaded example.com, danluu.com, and `http://info.cern.ch` in the browser.
- **MIME types.** One shared MIME type and the MIME Sniffing standard's algorithms, used by the loader and image decoding.
- **Cookies.** The current cookie draft (RFC 6265bis, draft 22): parsing, storage with the public suffix list, `SameSite`, prefixes, and the Cookie header, in memory or on SQLite. Not yet called by Fetch: pull request 271 is in review.
- **Structured fields.** `WebSecurity` has a parser for HTTP Structured Field Values (RFC 9651).
- **Content Security Policy.** `WebSecurity` parses CSP Level 3 policies from headers and `<meta>` and answers the spec's checks: requests and redirects, responses, inline scripts, styles, and attributes (nonces, hashes, `'strict-dynamic'`, `'unsafe-hashes'`), `javascript:` URLs, form submissions, `frame-ancestors`, `base-uri`, and `eval` and WebAssembly. Violations come back as data. Not yet called by Fetch or documents; `Packages/WebSecurity/AGENT.md` says where they must call it.
- **Mixed content and secure contexts.** `WebSecurity` decides which origins and URLs are potentially trustworthy, which environments are secure contexts, which requests mixed content upgrades or blocks, and what `upgrade-insecure-requests` upgrades. Not yet called by Fetch either.
- **HSTS.** `WebSecurity` parses `Strict-Transport-Security` (RFC 6797), keeps Known HSTS Hosts in memory or on SQLite with a clock passed in, matches subdomains, and upgrades `http` URLs. A browser-supplied preload list plugs in; none is bundled. Not yet called by Fetch.
- **Permissions Policy.** `WebSecurity` parses `Permissions-Policy` (on the structured field parser) and `<iframe allow>`, inherits policies into frames, and answers whether a feature is enabled in a document for an origin, with violation reports as data. Its registry holds seven features so far. Not yet called by documents.

## Conformance

| Suite                           | Passing | Total |
| ------------------------------- | ------: | ----: |
| WPT `url/` (all files)          |   4,158 | 4,165 |
| WPT MIME types                  |     958 |   958 |
| WPT data URLs                   |      72 |    72 |
| WPT referrer policy             |     212 |   212 |
| WPT redirect mode               |      50 |    60 |
| WPT mixed content               |     468 |   468 |
| WPT upgrade-insecure-requests   |     492 |   492 |
| http-state cookie parser corpus |     195 |   222 |

The URL failures come from the system's ICU; the redirect-mode failures need CORS; the cookie differences are deliberate changes in the draft since RFC 6265.

## What does not work yet

- HTTP/2, compressed responses (gzip, brotli), streaming bodies, connection reuse, and the HTTP cache: issue 262, paused.
- CORS: cross-origin CORS requests fail closed.
- Enforcing Content Security Policy, mixed content, and HSTS (Fetch and documents do not call `WebSecurity` yet), an HSTS preload list, authentication, service workers.

## Decisions worth knowing

- **Fetch writes its own HTTP/1.1 on Network.framework** rather than using URLSession. App Transport Security blocks plain `http` through URLSession in the sandboxed app, and owning the connection lets Fetch follow its standard for redirects, cookies, and caching.
- **The cookie draft, not the RFC.** RFC 6265bis is still a draft, but it is what browsers implement.
- **The public suffix list is bundled**, updated by a script from a pinned upstream commit.

## Read more

- `Packages/WebURL/AGENT.md`, `Packages/Fetch/AGENT.md`, `Packages/MIMESniffing/AGENT.md`, `Packages/Cookies/AGENT.md`, `Packages/WebSecurity/AGENT.md`
- Issues 13, 223, 247, 262, 269
