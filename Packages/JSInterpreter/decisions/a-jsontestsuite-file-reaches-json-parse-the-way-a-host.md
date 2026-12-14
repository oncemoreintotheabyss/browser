# A JSONTestSuite file reaches `JSON.parse` the way a host decodes a UTF-8 resource

The Encoding Standard's UTF-8 decode, as `Response.json()` uses it: a leading byte order mark is dropped and each invalid sequence becomes U+FFFD.
Every `n_` file with invalid bytes is malformed around them too, so replacement decides none of them.
Rejected: rejecting invalid UTF-8 before parsing, which tests a decoder the engine does not have, since `JSON.parse` takes a string, not bytes.
