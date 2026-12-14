# `HTTPTransport.fetchStreaming(_:)` hands the body over as it arrives, as a `TransportStream` (final URL, `Content-Type`, `Content-Disposition`, `Content-Length`, and an `AsyncThrowingStream` of chunks), for downloads written to disk with progress (issue 505)

A requirement with a default (the whole body as one chunk, after `fetch`), so every existing transport and test fake still conforms; `FetchTransport` passes Fetch's body stream through.
Rejected: a separate streaming protocol (a caller holding `any HTTPTransport` could not ask for it).
