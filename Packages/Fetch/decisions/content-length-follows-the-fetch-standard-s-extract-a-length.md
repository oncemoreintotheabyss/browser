# `Content-Length` follows the Fetch standard's "extract a length", not RFC 9112 section 6.3 rule 5

(#797).
The standard says HTTP's model is not compatible with web content: values that disagree are still a network error, but a value that is not a run of digits (`aaaah`, `-1`, `+5`, empty) is no length, and the body ends with the connection.
Rejected: RFC 9112's unrecoverable error for every invalid value, which fails pages browsers load.
A length too large for `Int` is treated as disagreeing values.
