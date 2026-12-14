# Values are kept unresolved until computed

`SpecifiedLength` is a sum of amounts per unit plus a percentage, so `2em`, `50%`, and `calc(100% - 2em)` are one type, and `em` resolves against the element the value ends up on.
`calc()` is evaluated while parsing as far as it is linear (sums, and products and quotients by numbers); the other math functions are kept as calculation trees until computed (see the math functions decision).
