# Names and values are compared code point for code point, not with Swift's `==`

Selectors compares with "identical to".
Swift's string equality is canonical equivalence, which calls the Kelvin sign equal to `K` and U+00C4 equal to `A` with a combining diaeresis; wpt tests both.
Local names, IDs, and attribute values are compared as UTF-8 here.
Classes are compared by the conformer (`hasClass`), so that is the conformer's to get right.
