# Multi-byte indexes are `[UInt32]`, all of them

Only index Big5 has code points above U+FFFF, but one `CodePointIndex` type for five indexes is simpler than two, and the cost is about 175 KB of static data.
