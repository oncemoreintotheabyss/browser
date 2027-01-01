# A test page's request goes out again when its connection to wptserve was never made

(#1886.)
Under load, wptserve accepts connections on one Python thread and macOS caps its listen backlog at 128, so new connections stall for seconds at a time, and whichever page hits a stall fails; an `.h2.` page, whose requests share one connection, fails all its subtests at once.
`WPTResendingNetwork`, under each page's `Fetcher`, sends a request again, at most twice, when its connection was refused, not made within the timeout ("no connection within N seconds"), or failed its TLS handshake: nothing reached the server, so any method is safe to resend.
A safe method (`GET`, `HEAD`) also goes out again when its connection was lost or timed out any other way, since a resend changes nothing on the server; a page that loses its connection on purpose sees the same failure after the resends.
A response that never came within the timeout ("no response within N seconds") reaches the page as it is, since pages wait on slow responses on purpose, and a resend would triple that wait.
So does any other failure of an unsafe method once its connection was made.
It matches the transport's message text, since `NetworkError.Kind` has no case for a connect timeout and adding one is a contract change for a test-only need.
A body that fails after its head is not resent by `WPTResendingNetwork`: by then `Fetcher` has handed the response on.
A safe request whose body stalls ("no response within N seconds" after its head) goes out once more, as `WPTPageFetcher` asks of `PageFetcher`, where the body is read whole: the URL-tagged log (#1996) showed an `.h2.` page's seven heads arrive and then nothing on the connection for ten seconds.
Rejected: a longer timeout (see the sixteen-slots decision), and fewer page slots, which slows every run to cover a rare stall.
