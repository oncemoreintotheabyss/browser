# The parser reads component values, not tokens or text

A style rule's prelude and the arguments of a functional pseudo-class are already component values, so the selector grammar is matched against them directly: an attribute selector is a `[]` block, `:is()` is a function, and commas at the top level are the only commas.
Text is parsed by asking `CSSParser` for component values first.
Rejected: `CSSParser`'s "parse a comma-separated list of component values", which drops the empty group after a trailing comma that makes `a,` invalid.
