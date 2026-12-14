# A `with` is an environment whose one slot holds its object, and a reference it may intercept is resolved into a register

The register holds the `with` object that has the binding (asked innermost first) or undefined, and the read and the write of a compound assignment both use it, so the name is resolved once.
Rejected: a dynamic scope chain in the interpreter for every name in a function containing `with` (every reference would pay for it).
Known limit: an identifier inside a destructuring pattern is resolved after its value is taken from the source, not before; only a Proxy or an @@unscopables getter could tell.
