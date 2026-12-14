# The representation follows the grammar

A `CompoundSelector` is an optional type selector and then subclass selectors, so a type selector cannot be anywhere but first, and a `ComplexSelector` is two parallel arrays in source order.
Rejected: one flat array of simple selectors and combinators, which makes invalid states representable; and storing the compounds right to left for the matcher, which makes the data read backwards for everyone else.
