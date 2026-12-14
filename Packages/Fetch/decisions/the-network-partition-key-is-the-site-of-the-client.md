# The network partition key is the site of the client's top-level origin, with no second part

, using `Cookies.Site` and its public suffix list.
It is part of `HTTP1Endpoint`, so reuse and the per-endpoint limit are both per partition.
An opaque top-level origin gets a key of its own per request (an opaque origin has no identity in `WebURL`), and a request with no client (the address bar) shares the no-partition endpoint.
Rejected for now: a second part (Chromium adds whether any ancestor is cross-site), which the standard leaves to the implementation.
