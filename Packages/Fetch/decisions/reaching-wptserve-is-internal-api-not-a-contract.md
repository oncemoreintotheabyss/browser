# Reaching wptserve is internal API, not a contract

(#1365): `TestServerAccess` and `NetworkFrameworkHTTP(timeout:testServer:)` are internal, so only `@testable import Fetch` reaches them and the app cannot resolve WPT names locally or trust wptserve's authority.
The names are mapped at connect time (the TLS server name and the certificate check keep the URL's host), with no proxies, no HTTP/3, and no TLS session resumption: every host is 127.0.0.1 on one port, and with resumption on, a cross-host redirect failed with an SSL protocol error.
Rejected: `/etc/hosts` and the system trust store (machine-wide, need root), and a public test-only initializer (callable from the app).
Another package that needs wptserve through Fetch makes this a public contract change first.
