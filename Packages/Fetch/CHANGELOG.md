# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- The Fetch conformance rows count the whole fetch and referrer-policy directories, with the files not run yet.
- Fetch can speak HTTP/3 over QUIC to servers that offer it with Alt-Svc, behind NetworkFrameworkHTTP(isHTTP3Enabled:), off by default.
- Fetch's referrer "client" follows the standard for srcdoc documents, documents with opaque origins, and workers.
- Fetch sends SameSite cookies by the request client's site for cookies, so cross-site requests and frames with cross-site ancestors no longer get them.
- Fetch goes through the system's HTTP, HTTPS (CONNECT), and SOCKS proxies, with its exceptions.
- Fetch asks for the rest of a stored partial response, with If-Range, and has the cache combine the parts.
- Fetch serves a stale-while-revalidate response at once to a request with a client and validates it in the background.
- Fetch's HTTP/2 connection stops a server that sends past the receive windows it offered, with FLOW_CONTROL_ERROR.
- Request.networkPartitionKey gives the request's network partition key as text, for the HTTP cache to partition by.
- Fetch speaks HTTP/2 to https servers that choose h2 by ALPN: many requests on one connection, with flow control and HPACK.
- Fetch partitions its connections by the site of the request client's top-level origin, a new RequestClient.topLevelOrigin.
- Fetch opens at most six connections to one endpoint at once; further requests wait in order for one to close.
- RequestClient carries the client's creation URL, origin, and referrer policy, which a request's "client" origin, referrer, and referrer policy now become.
- Fetcher takes an HSTSStore: it stores Strict-Transport-Security from https responses and upgrades requests to Known HSTS Hosts.
- Main fetch runs Content Security Policy, mixed content, and upgrade-insecure-requests through WebSecurity for a request given a RequestClient, and WPT's mixed-content and upgrade-insecure-requests data run through Fetcher.
- Retried an idempotent request on a new connection after any failure before its response on a reused one, not only a lost connection, except a cancelled fetch or a timeout.
- Added `HTTPCachePartition`, the HTTP cache as HTTP-network-or-cache fetch uses it, and `Fetcher(httpCache:)`: stored responses per cache mode, conditional requests for stale ones, 304s freshening them, and invalidation after unsafe methods.
- Reused persistent HTTP/1.1 connections per scheme, host, and port, and retried an idempotent request once on a new connection when a reused one turns out to be closed.
- Streamed HTTP response bodies as they are read, reading the connection only as fast as the body is consumed, over a transport protocol the tests drive with a scripted server.
- Decoded the gzip, deflate, and br content codings with Apple's Compression framework, a piece at a time, and sent `Accept-Encoding: gzip, deflate, br`.
- Rewrote the HTTP/1.1 response parser to read incrementally, in linear time, as events (head, body bytes, end): strict status lines, `Content-Length` lists and conflicts, chunk sizes and line ends, `Transfer-Encoding` rules, 101 and HTTP/1.0 framing errors, head and chunk-line size limits, persistence per RFC 9112 section 9.3, and a cut-short response told apart from a malformed one. Tested on recorded byte streams split at every boundary.
- Sent cookies and stored `Set-Cookie` headers through an optional `CookieStore` from the `Cookies` package, on every redirect hop.
- Conformance results are reported under the new "Networking" area instead of "URL and encoding".
- Ported web-platform-tests' redirect tests (method, count, schemes, data: URLs, modes), header tests at the header list level, and ran the referrer policy expectations of `referrer-policy/spec.src.json`.
- Added `NetworkFrameworkHTTP`, HTTP/1.1 over Network.framework, and `NetworkError` kinds for failures.
- Added `Fetcher` with fetch, main fetch, scheme fetch (`about:blank`, `data:`, `file:`), HTTP fetch, HTTP-redirect fetch, and the request headers of HTTP-network-or-cache fetch; `Request`, `Response`, `HeaderList`, `Method`, `ReferrerPolicy`, and `DataURL`. Ran web-platform-tests' `data:` URL data.
- Generated the Fetch package.
