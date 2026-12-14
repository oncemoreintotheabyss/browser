# `no-store` and `only-if-cached` in a request's `Cache-Control` are read in `PrivateCache.storedResponse(for:)`, not mapped to Fetch's cache modes

`no-store` selects nothing (and, as before, stores nothing); `only-if-cached` gets the stored response if it needs no validation, else a 504 the cache makes, which Fetch serves because it needs none (RFC 9111 section 5.2.1.7).
Rejected: turning the directives into Fetch's `no-store` and `only-if-cached` modes, which differ (the mode's miss is a network error, not a 504; the mode reuses stale responses) and would put RFC 9111's request directives in Fetch, beside the other ones read here.
