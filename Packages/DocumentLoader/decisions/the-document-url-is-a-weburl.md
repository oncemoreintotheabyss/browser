# The document URL is a `WebURL`

, the engine's URL record, not Foundation's `URL`.
Links on the page will be resolved against it with the WHATWG parser.
Foundation's `URL` only appears inside `URLSessionTransport` and file reading.
