# `CSPDirective` parses its value into `sourceList` once, when it is made

Tokens that are not source expressions are dropped from `sourceList` (they match nothing) but kept in `value` for serialization.
`'none'` is a keyword that matches nothing, which is what the spec's `'none'` special case amounts to.
