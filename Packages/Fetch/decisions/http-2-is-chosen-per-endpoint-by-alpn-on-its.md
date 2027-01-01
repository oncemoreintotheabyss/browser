# HTTP/2 is chosen per endpoint by ALPN on its first connection, and remembered

, offering `h2` then `http/1.1`.
An endpoint that answers `http/1.1` hands that connection to the HTTP/1.1 pool as an idle one (`HTTP1ConnectionPool.adopt`, within the per-endpoint limit), and is connected to without ALPN from then on; one that answers `h2` gets one shared connection, opened by the first request while the others wait for it.
One connection per endpoint, as browsers do; a second one is opened only when the first can take no more (GOAWAY, failure).
A connection with no stream open for 170 seconds is closed with a GOAWAY: Firefox's time, longer than the HTTP/1.1 pool's 30 seconds, so that a reader who follows a link after a minute does not pay for a new TLS handshake.
Frames are written by one writer in the order they were queued, so header blocks reach the server in the order the shared HPACK encoder made them.
Receive windows are opened as the body is read, a quarter of the window at a time, which is the backpressure HTTP/1.1 gets from TCP.
Rejected: `URLSession` for HTTP/2 (App Transport Security, and its own redirects, cookies, and cache, as for HTTP/1.1), and a connection per request (no multiplexing, a TLS handshake each).
