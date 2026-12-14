# Character tokens are one code point each

This is what the specification emits, and tree construction looks at each one (whitespace, U+0000, anything else).
Rejected: runs of text as a `String`, which is faster but pushes the splitting onto every consumer; it can be added later as an optimization inside the package.
