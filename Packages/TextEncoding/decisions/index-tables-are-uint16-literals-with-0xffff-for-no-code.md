# Index tables are `[UInt16]` literals with 0xFFFF for "no code point"

U+FFFF is a noncharacter no index maps to.
Rejected: `[UInt16?]` (twice the memory, and the big multi-byte tables will want the same representation), and U+FFFD as the marker (fatal mode has to tell an unmapped pointer from a mapped U+FFFD, which gb18030 has).
