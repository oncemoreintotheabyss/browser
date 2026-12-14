# The parser works on an array of Unicode scalars with an integer pointer, and keeps the standard's "decrease pointer by 1" arithmetic as written

Rejected: restructuring into a hand-optimized scanner, which would be faster but could no longer be checked against the standard line by line.
Correct before fast.
