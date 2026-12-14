# `snapToInteger` requires both bounds and returns `Int?`

The specification's bounds are optional, but an unbounded integral Number may not fit an `Int`, and the only caller in scope (the radix of `Number.prototype.toString`) has bounds.
`numberToString` itself takes the radix as an `Int` with a precondition, being the abstract operation, which is only ever called with a valid radix.
