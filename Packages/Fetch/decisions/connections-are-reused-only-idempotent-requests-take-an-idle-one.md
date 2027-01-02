# Connections are reused; only idempotent requests take an idle one, and they are retried once when it turns out to be closed

RFC 9112 section 9.3.1 lets a client retry an idempotent request (RFC 9110 section 9.2.2) automatically, and a server closing an idle connection just as a request goes out on it is the common case, so a request that gets no byte of response on a reused connection goes out once more on a new one, whatever error the connection gave (a write to a connection the server closed can report a reset, a broken pipe, or a cancellation), unless the fetch itself was cancelled or the wait timed out.
A response cut short after it started is not retried.
A `POST` (or any method that is not idempotent) always opens a new connection, so it never meets a stale one and never needs a retry; its connection is still pooled afterwards.
A connection goes back to the pool only when its response was read to the end, the response allows persistence (section 9.3: not `close`, not HTTP/1.0 without `keep-alive`, not close-delimited, not `Transfer-Encoding` with `Content-Length`), and no bytes are left over.
Idle connections are closed after 30 seconds, six kept per endpoint, the clock passed in.
One task per pool sleeps until the oldest is due, and only while any is idle, so a pool at rest wakes nothing.
The pool belongs to a `NetworkFrameworkHTTP` value, shared by its copies; the app's engine keeps one for its lifetime.
When no value holds the pool any more it closes its idle connections, since Network.framework keeps a connection open until it is cancelled; a pooled connection holds its pool weakly for that.
An HTTP/1.1 request says `Connection: keep-alive`, which the protocol does not need but every shipping browser sends and web-platform-tests check for (#4279).
Rejected: retrying every method that got no response (a `POST` might have been processed).
