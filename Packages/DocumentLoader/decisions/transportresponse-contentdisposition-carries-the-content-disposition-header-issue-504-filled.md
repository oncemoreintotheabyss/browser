# `TransportResponse.contentDisposition` carries the `Content-Disposition` header (issue 504), filled by `FetchTransport` and `URLSessionTransport`, so the Swift engine can save an attachment instead of showing it

An additive field with a `nil` default; the loader itself does not read it.
