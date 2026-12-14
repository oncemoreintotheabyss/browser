# Fetch replaces the transport and the file reading, behind the same API

`FetchTransport` is the default `HTTPTransport`, and `file`, `about:blank`, and `data:` URLs go to Fetch's scheme fetch, so redirects follow the Fetch standard (not `URLSession`'s), plain `http` works in a sandboxed app (Fetch's HTTP layer is Network.framework, which App Transport Security does not cover), `X-Content-Type-Options: nosniff` reaches MIME sniffing (`TransportResponse.isNoSniff`, a new field with a default), and a failure is Fetch's `NetworkError` with a kind (thrown by the transport; the loader's `transportFailed` keeps its message).
`about:blank` and `data:` URLs now load instead of being `unsupportedScheme`.
A missing file is still `unreadableFile(path:)`.
`URLSessionTransport` stays, unused by default, because callers name it.
Tests use Fetch over `FixtureNetwork`, a fake HTTP layer serving the same fixture files, so the redirect test goes through Fetch's redirect handling.
Rejected: a new `LoadingError` case for network errors (every exhaustive `switch` over `LoadingError` in other packages would break); returning Fetch's `Response` from `response(for:)` (a breaking change; see Seams).
