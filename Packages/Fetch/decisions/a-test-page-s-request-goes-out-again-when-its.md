# A test page's request goes out again when its connection to wptserve was never made

(#1886.)
Under load, wptserve accepts connections on one Python thread and macOS caps its listen backlog at 128, so new connections stall for seconds at a time, and whichever page hits a stall fails; an `.h2.` page, whose requests share one connection, fails all its subtests at once.
`WPTResendingNetwork`, under each page's `Fetcher`, sends a request again, at most twice, when its connection was refused or not made within the timeout ("no connection within N seconds"): nothing reached the server, so any method is safe to resend.
A failure after the connection was made reaches the page as it is.
It matches the transport's message text, since `NetworkError.Kind` has no case for a connect timeout and adding one is a contract change for a test-only need.
Rejected: a longer timeout (see the sixteen-slots decision), and fewer page slots, which slows every run to cover a rare stall.
