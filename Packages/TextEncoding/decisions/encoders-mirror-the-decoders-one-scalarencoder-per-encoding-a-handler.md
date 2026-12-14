# Encoders mirror the decoders: one `ScalarEncoder` per encoding, a handler per item, and `StreamingEncoder` running it

The "html" error mode is `encode or fail` in a loop that encodes "&#NNN;" after each error, which is what processing the queue with the reference prepended does.
While the legacy multi-byte encoders landed one family per pull request, the ones not written yet used `PendingEncoder` (ASCII only), as the decoders once used `PendingDecoder`; it is gone now.
A legacy multi-byte encoder finds pointers through `PointerIndex`, a dictionary built from the `CodePointIndex` on first use.
Rejected: a linear search per scalar value (index gb18030 has 23,940 entries), and generating the reverse tables (twice the generated code for what a few milliseconds compute).
