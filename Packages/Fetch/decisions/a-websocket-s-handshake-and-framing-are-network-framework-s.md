# A WebSocket's handshake and framing are Network.framework's

(#3275): `WebSocketChannel` opens an `NWConnection` with `NWProtocolWebSocket`, which writes the opening handshake, checks `Sec-WebSocket-Accept`, and frames messages.
The request still goes through `Fetcher.fetch` in the WebSocket mode, so main fetch's checks and HTTP-network-or-cache fetch's headers are the ones every request gets; only HTTP-network fetch differs, asking the `HTTPNetwork` to open a connection (`openWebSocket(_:)`) instead of to send the request.
Its header list is handed to Network.framework as additional header fields, beside the `Host`, `Upgrade`, `Connection`, and `Sec-WebSocket-*` fields Network.framework writes.

Rejected: the handshake over our own HTTP/1.1 client and RFC 6455 framing of our own.
It would give the handshake response to fetch whole, but it needs the connection pool to give up a connection after a 101, and it is a second WebSocket implementation beside the system's.
Rejected: a separate path that repeats main fetch's checks before connecting; it would be a second copy of main fetch's order of steps.

Known limits: Network.framework offers no extensions, so `extensions` is always empty, and it hands on only the response header fields it does not handle itself.
The handshake's response status and its other fields never reach fetch, which sees a 101 with the fields it is given.
