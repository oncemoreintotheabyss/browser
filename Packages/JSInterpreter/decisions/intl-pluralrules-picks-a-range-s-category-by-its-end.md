# Intl.PluralRules picks a range's category by its end

PluralRuleSelectRange is implementation-defined; `selectRange` gives the end's category, which CLDR's plural ranges give for most locales, until the Intl package has those ranges (#3043).
Rejected: holding `selectRange` back until then, since test262 checks only its arguments and English.
A notation's exponent (the `c` operand) is the number's magnitude for scientific, a multiple of three for engineering, and thousands up to trillions for compact in every locale, until NumberFormat's compact patterns come from CLDR (#2726).
SetNumberFormatDigitOptions lives here beside the option readers, and the Intl package's `NumberDigitOptions` holds what it resolves, so NumberFormat can share both.
