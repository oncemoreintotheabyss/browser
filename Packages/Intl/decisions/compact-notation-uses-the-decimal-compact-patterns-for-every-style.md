# Compact notation uses the decimal compact patterns for every style

The compact notation writes the number by CLDR's compact decimal pattern for its power of ten and plural category, and the style's pattern (percent, currency, or unit) goes around that, so the currency style writes `$` and `1.2K` as `$1.2K`.
Rejected for now: CLDR's compact currency patterns (`¤0K`), a second set of data that ICU uses and that gives the same text for the common locales; a locale whose currency short pattern differs is a known limit.
The plural category that picks the pattern is the rounded number's, with the compact exponent as the `c` operand, as ICU selects it.
A pattern that is all zeros, such as Japanese `0` for thousands, leaves the number as it is.
For powers above CLDR's highest, `10^14`, the exponent grows with the highest power's pattern, so a quadrillion is `1000T`.
