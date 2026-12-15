# A 204 or 304 that declares a body closes its connection

A 204 or 304 has no body (RFC 9112 section 6.3), but a server that sends `Transfer-Encoding` or a nonzero `Content-Length` with one may send a body after the head anyway; wptserve's `status.py` does.
Kept in the pool, the connection hands those bytes to the next response, which fails as malformed; that made `fetch/api/basic/response-null-body.any.js` fail at random (#1566).
So such a response closes its connection instead of returning it to the pool.
A 304 may send `Content-Length` legitimately, as the length of the stored representation, and loses its connection too; that costs a new connection, never a wrong response.
Rejected: checking a pooled connection for bytes before reusing it, which still races a body that arrives late; and retrying a reused connection whose response does not parse, which sends the request twice to a server that answered it.
