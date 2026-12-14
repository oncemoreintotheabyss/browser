# Cookie text is bytes, and the public API carries it as `String`s whose code points are the bytes (U+0000 to U+00FF), the same isomorphic form `Fetch` uses for header values

Every length in the draft is in octets, every comparison is bytewise, and a `Cookie` header must give back exactly the bytes a server sent, including bytes that are not UTF-8.
A `Set-Cookie` string holding a code point above U+00FF is not a byte string and is ignored.
Callers with UTF-8 text (`document.cookie`) encode it to UTF-8 and isomorphic-decode it first, as HTML says.
Rejected: `[UInt8]` in the API (every caller converting), and UTF-8 `String`s (lossy for non-UTF-8 bytes, and the octet counts would need re-encoding).
