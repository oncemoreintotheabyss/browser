# Origins are `WebURL.Origin`, and the package depends on `WebURL`

An opaque origin is never the same as another, so `'self'` in an opaque-origin document matches nothing and an opaque `frame-ancestors` ancestor matches nothing (its serialization `null` is not a URL).
Rejected: a protocol over URLs, which would only re-describe `WebURL` for no second implementation; Fetch already passes `WebURL`s.
