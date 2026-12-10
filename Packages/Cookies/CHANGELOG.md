# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Report http-state and publicsuffix-list with upstream totals: every file is run.
- Conformance results are reported under the new "Networking" area instead of "URL and encoding".
- Port web-platform-tests' `Max-Age` and cookie size tests.
- `SQLiteCookieStore`: a persistent cookie store on the system SQLite.
- `Site` and `SameSiteStatus(url:siteForCookies:)`, for callers working out a request's same-site status.
- Port web-platform-tests' cookie name, value, invalid attribute, path, and prefix tests.
- Run the http-state parser and date tests under the ratchet.
- `CookieStore` and `InMemoryCookieStore`: the storage model (RFC 6265bis section 5.7) with expiry, replacement, excess removal, and the end of a session, and the retrieval algorithm that builds the `Cookie` header (5.8.3), with a clock passed in.
- Bundle the Public Suffix List with `script/update-public-suffix-list`, and run its tests under the ratchet.
- Parse `Set-Cookie` field values and their attributes (RFC 6265bis section 5.6).
- Parse cookie-dates (RFC 6265bis section 5.1.1).
- Generated the Cookies package.
