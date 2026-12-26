# A number range collapses as ICU's default does

CollapseNumberRange is implementation-defined, and test262 expects ICU's output, so the range follows ICU's default (`UNUM_RANGE_COLLAPSE_AUTO`) over our parts rather than ICU's modifiers.
Each end's pieces split into the digits, the affix around them (sign, currency, percent sign, compact abbreviation), and the unit outermost; a literal belongs with its neighbor on the far side of the digits.
A unit both ends write the same is shared; then an affix both write the same is shared only when it is longer than one code point, so `$3 – $5` but `+$2.90–3.10` and `3 - 5 €`.
Where anything is repeated, the separator gets a space on each side that has none, as ICU adds.
Rejected: CLDR's plural ranges, which ICU uses to share a long unit name whose plural differs between the ends (`1–5 meters`); we share a unit only when both ends write it the same, so `1 meter – 5 meters`, a known limit.
The approximately sign goes where the sign goes, found by writing the number with its sign always shown, so `~$3`, `~-$3`, and `~3 €`.
