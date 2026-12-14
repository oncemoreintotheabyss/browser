# The pattern is scanned once before it is parsed

Without `u` or `v`, whether `\5` is a backreference depends on how many groups the whole pattern has (B.1.2 AtomEscape), and whether `\k` is one depends on whether any group has a name (B.1.2.9 ParsePattern parses twice).
`CaptureScan` counts groups and finds names in one pass that skips escapes and classes, so the parser runs once with every grammar parameter known.
Rejected: parsing twice as ParsePattern describes (same result, twice the work, and the first parse's DecimalEscapes would still need the count).
