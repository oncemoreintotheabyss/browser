# Fixtures are golden files, recorded then reviewed

A `.tokens` file is one line per token: the source range and Swift's own description of the kind.
Rejected: a hand-written token formatter, because a `switch` over every token kind is more code to keep right than the output is worth.
