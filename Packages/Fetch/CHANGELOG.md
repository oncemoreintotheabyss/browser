# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Sent cookies and stored `Set-Cookie` headers through an optional `CookieStore` from the `Cookies` package, on every redirect hop.
- Conformance results are reported under the new "Networking" area instead of "URL and encoding".
- Ported web-platform-tests' redirect tests (method, count, schemes, data: URLs, modes), header tests at the header list level, and ran the referrer policy expectations of `referrer-policy/spec.src.json`.
- Added `NetworkFrameworkHTTP`, HTTP/1.1 over Network.framework, and `NetworkError` kinds for failures.
- Added `Fetcher` with fetch, main fetch, scheme fetch (`about:blank`, `data:`, `file:`), HTTP fetch, HTTP-redirect fetch, and the request headers of HTTP-network-or-cache fetch; `Request`, `Response`, `HeaderList`, `Method`, `ReferrerPolicy`, and `DataURL`. Ran web-platform-tests' `data:` URL data.
- Generated the Fetch package.
