# Tokens carry decoded values

(identifier StringValue, number, string code units, cooked and raw template text).
Simple for the parser, and correct first.
Rejected for now: tokens that are only a kind and a range, with values decoded on demand; that avoids allocations and is the likely next step if profiling the parser says so.
