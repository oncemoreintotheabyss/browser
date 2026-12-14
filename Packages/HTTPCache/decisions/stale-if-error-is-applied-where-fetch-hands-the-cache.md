# `stale-if-error` is applied where Fetch hands the cache the network's answer

(`store(_:for:)`): for a 500, 502, 503, or 504 within the stored response's or the request's window, the stored response is returned instead, unless `must-revalidate` or `no-cache` forbids serving it stale.
A network error reaches the cache only through `responseAfterNetworkError(validating:for:)`, which Fetch calls when a validation fails (not when nothing was stored, and not when cancelled): the stored response is served however stale, or within its `stale-if-error` window if it has one, with the same two directives forbidding it.
Rejected: offering the cache every network error, which would add a lookup to every failed miss for nothing; and serving stale on any 5xx without `stale-if-error` (`stale-503`), which RFC 9111 section 4.2.4 does not allow.
