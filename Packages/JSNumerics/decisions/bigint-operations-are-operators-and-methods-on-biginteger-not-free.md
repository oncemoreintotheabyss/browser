# BigInt operations are operators and methods on `BigInteger`, not free functions

Arithmetic reads as arithmetic in the engine, and `BigInt::add` as a function would only wrap `+`.
The conversions, which have names of their own in the specification, stay free functions like the rest of this package.
`BigInteger` is a sign and a `BigNatural` magnitude, the big-natural type the formatting functions already used, extended with multiplication, Knuth's long division, and shifts.
Rejected: a third-party big integer, which needs an issue and would still need the two's complement bitwise semantics written here; and two's complement storage, which makes every arithmetic operation pay for what only the bitwise ones need.
