# The corpus's `comment` entries are ignored

The specification's tokenizer consumes comments without producing a token, so `CSSTokenizer` has no comment token.
Rejected: adding a comment token to match the corpus, because every consumer would have to skip it.
A comment still shows as a gap between source ranges.
