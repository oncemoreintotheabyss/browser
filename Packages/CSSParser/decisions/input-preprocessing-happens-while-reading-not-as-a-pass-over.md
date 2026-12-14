# Input preprocessing happens while reading, not as a pass over the text

`CSSInputStream` reads UTF-8 bytes and filters each code point as it decodes it.
Rejected: building a preprocessed copy of the text first, because offsets into the copy would no longer be offsets into the original, and it doubles the memory for a stylesheet.
