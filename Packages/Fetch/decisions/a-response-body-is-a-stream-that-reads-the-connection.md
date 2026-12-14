# A response body is a stream that reads the connection only when it is read; that is the backpressure

`HTTP1BodyReader` asks the connection for bytes only when the parser has none for the next piece, so unread bytes wait in the socket buffer and TCP's window slows the server.
The standard's buffer with a lower and an upper limit, between which the fetch is suspended and resumed, collapses to a buffer of one piece; reading ahead can be added inside the reader without changing anything above it.
The stream is `AsyncThrowingStream(unfolding:)`, which is pull-based; content decoding (`DecodingBodyReader`) pulls the same way, so the pace carries through.
Dropping the body before its end closes the connection.
A body that cannot be read throws a `NetworkError`.
Rejected: a producer task feeding an `AsyncThrowingStream` continuation, which buffers without limit or drops.
