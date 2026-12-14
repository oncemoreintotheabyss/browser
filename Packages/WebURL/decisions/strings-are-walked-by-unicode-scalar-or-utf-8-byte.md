# Strings are walked by Unicode scalar or UTF-8 byte, never by `Character`

A `Character` is a grapheme cluster, so `[` followed by a combining mark, or CR LF, would compare wrongly.
