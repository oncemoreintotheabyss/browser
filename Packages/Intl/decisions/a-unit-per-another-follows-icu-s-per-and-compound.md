# A unit per another follows ICU's per and compound patterns

A unit per another that CLDR has a pattern for, such as `kilometer-per-hour`, takes that pattern.
Any other is built as ICU builds it: the numerator's pattern for the number's plural category goes into the denominator's `perUnitPattern` (`{0}/s`), or where the denominator has none, into the locale's `compoundUnitPattern` with the denominator's `one` pattern, its placeholder taken out, as `{1}`.
Rejected: CLDR's full unit grammar (prefixes, powers, gender and case inflection), which ECMA-402's sanctioned units never need.
The text around the number is split as ICU splits it: whitespace at either end is a `literal` part and the rest a `unit` part, so `時速 {0} キロメートル` gives `unit`, `literal`, the number, `literal`, `unit`.
`unit-patterns.txt` keeps only ECMA-402's sanctioned single units and CLDR's units that are one sanctioned unit per another.
