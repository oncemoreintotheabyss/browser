# Names, strings, whitespace, comments, and digits are read as runs of bytes where that is safe

`CSSInputStream.consumeBytes(while:)` skips a run that needs no decoding and no preprocessing, and the value is the source text of the run; anything else (an escape, a non-ASCII code point in a name, CR, FF, U+0000) falls back to the code point loop that follows the specification step by step.
On an Apple Silicon laptop, a release build went from about 55 MB/s to about 95 MB/s on the 3.6 MB Tailwind stylesheet of the corpus.
Rejected for now: interning names and avoiding a `String` per token, which would change the token type; revisit if profiles of the whole engine show the tokenizer.
