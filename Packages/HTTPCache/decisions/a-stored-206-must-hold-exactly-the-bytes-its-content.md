# A stored 206 must hold exactly the bytes its `Content-Range` names

, else it is not stored: slicing a range out of a body that disagrees with its range would serve the wrong bytes. cache-tests' four `partial-store-partial-*` tests send `bytes 4-9/10` with a five-byte body, so they stay expected failures.
A 206 never replaces a stored complete response and is never served to a request without `Range`; a request with several ranges is not answered from the cache.
Rejected: trusting the body's length over `Content-Range`, which would make those tests pass by serving bytes the origin did not send for those positions.
