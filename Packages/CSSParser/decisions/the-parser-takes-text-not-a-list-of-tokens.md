# The parser takes text, not a list of tokens

The specification's entry points also accept token lists.
Nothing needs that yet: a consumer that already has component values matches them against its own grammar.
Add it when a caller needs it.
