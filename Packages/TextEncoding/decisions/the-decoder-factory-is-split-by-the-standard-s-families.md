# The decoder factory is split by the standard's families, with a table for the single-byte indexes

One `switch` over all 40 encodings is the obvious code but exceeds SwiftLint's cyclomatic complexity limit, and the lint config is shared.
`SingleByteIndex.indexes` is a one-entry-per-line table, and `Encoding.makeDecoder()` asks it first, then the legacy multi-byte family, then the rest.
Rejected: disabling the rule inline, and turning the function into a computed property (the rule only looks at functions), both of which dodge the check instead of meeting it.
