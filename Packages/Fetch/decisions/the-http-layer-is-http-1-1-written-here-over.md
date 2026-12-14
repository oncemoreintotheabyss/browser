# The HTTP layer is HTTP/1.1 written here over Network.framework, not `URLSession`

App Transport Security applies to `URLSession` in an app and refuses plain `http` (found by the SwiftEngine agent loading `http://info.cern.ch` from the sandboxed app, whose generated Info.plist cannot express an `NSAppTransportSecurity` exception); Network.framework is not subject to it.
`URLSession` would also follow redirects unless a delegate refuses them, keeps its own cookie and cache behavior that has to be switched off piece by piece, and reports failures as `URLError`.
With a connection of our own, redirects, cookies, and caching are exactly what Fetch does, and failures map onto `NetworkError.Kind` from `NWError` (DNS, TLS, POSIX codes).
The cost is writing HTTP/1.1 (`HTTP1Request`, `HTTP1ResponseParser`: chunked, `Content-Length`, close-delimited, interim 1xx, obsolete folding) and leaving HTTP/2 and content codings for later (see Seams).
Rejected: `URLSession` with a redirect-refusing delegate (ATS, and a `URLSession.AsyncBytes` streaming version hung the Swift 6.4 compiler in SIL); `URLSession` for `https` and Network.framework for `http` (two behaviors for one standard).
