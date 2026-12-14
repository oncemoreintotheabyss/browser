# The HTTP/1.1 client runs over a small transport protocol (`HTTP1Transport`: send, receive, close), so everything above the socket is tested without a network

Pooling, retries, streaming, and framing are in `HTTP1Client` and `HTTP1BodyReader`; `NetworkFrameworkTransport` only moves bytes and maps `NWError`.
Its timeout applies to connecting and to each wait for bytes, not to the whole response, since a streamed body may take as long as its reader does.
