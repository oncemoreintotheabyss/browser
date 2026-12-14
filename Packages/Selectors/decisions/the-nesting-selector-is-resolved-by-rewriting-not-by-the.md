# The nesting selector is resolved by rewriting, not by the matcher

`replacingNestingSelector(with:)` puts `:is()` of the parent rule's selectors where each `&` was, which is how CSS Nesting defines `&`.
Matching and specificity then need no parent rule: `:is()` already takes its most specific argument.
Rejected: giving the matcher a parent selector list to consult at every `&`, a second input that every caller would have to thread through for something that is fixed once the stylesheet is parsed.
The parent's selectors with a pseudo-element are left out, as the specification says.
"Contains the nesting selector" is decided from the parsed data, so an `&` inside a dropped item of a forgiving list does not count, where the specification counts the token.
