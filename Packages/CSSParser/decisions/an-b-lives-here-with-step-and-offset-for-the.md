# An+B lives here, with `step` and `offset` for the specification's A and B

The notation is defined by CSS Syntax, section 6, in terms of tokens, and css-parsing-tests has a file for it, so it belongs next to the tokenizer rather than in Selectors.
`CSSAnPlusB(_:)` matches a whole list of component values; a caller with `2n+1 of .item` passes the part before the `of`.
Rejected: single-letter property names, which the lint rules and the style guide both refuse.
