# The lexer scans a `[UInt8]` copy of the source's UTF-8

Byte indexing is fast and a `String` guarantees well-formed UTF-8.
Rejected: `String.UnicodeScalarView` (slow indexing); `Span` (cannot be stored in a copyable struct).
