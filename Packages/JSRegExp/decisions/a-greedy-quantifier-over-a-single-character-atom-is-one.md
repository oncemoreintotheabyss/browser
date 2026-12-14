# A greedy quantifier over a single-character atom is one instruction

`a*`, `.+`, `[^x]{2,}` and the like read as far as they can and leave one choice point that gives back a character at a time.
Such an atom always reads one character and has no groups, so the empty check and capture resets of RepeatMatcher have nothing to do; the result is the same, without a choice point per character.
