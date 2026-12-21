# Reaching wptserve is internal API, not a contract

(#1365, #1929): `TestServerAccess` and `NetworkFrameworkHTTP(timeout:testServer:)` have `package` access, so only this package's targets reach them (its tests, and `WPTPageFetching`, the test-support library other packages' test targets use), and the app cannot resolve WPT names locally or trust wptserve's authority.
The names are mapped at connect time (the TLS server name and the certificate check keep the URL's host), with no proxies, no HTTP/3, and no TLS session resumption: every host is 127.0.0.1 on one port, and with resumption on, a cross-host redirect failed with an SSL protocol error.
Rejected: `/etc/hosts` and the system trust store (machine-wide, need root), a public test-only initializer (callable from the app), and `@testable import Fetch` from other packages (it only builds with testing enabled, and leaves each package a copy of the page fetcher).
`WPTPageFetching` does not use Swift Testing, so it throws `WPTServerError` where the tests' copy used `#require`; the caller passes its own `Suites/wpt`, since the certificate authority is in the suite each package fetches.
