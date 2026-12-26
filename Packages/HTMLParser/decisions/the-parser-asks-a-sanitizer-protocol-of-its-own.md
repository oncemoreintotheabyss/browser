# The parser asks a sanitizer protocol of its own

(#3189.)
`HTMLTreeBuilder` takes its parser sanitizer configuration as `HTMLSanitizerConfiguration`, a protocol with the four questions tree construction asks, so the package depends on nothing new; WebSecurity's `SanitizerConfig` conforms in the page glue.
Rejected: depending on WebSecurity, which would pull URL parsing and CSP into every consumer of the parser.
Rejected: sanitizing in the consumer as events arrive, since the redirection of a replaced element's children and the adoption agency's pending redirects need the builder's stack of open elements.
Removed and replaced elements are still created (`.createElement`) and pushed, as the standard has it, and a consumer simply never sees them inserted; the standard creates them in an inert document, which is the consumer's business.
`appropriateInsertionPoint` returns the adjusted insertion location, since every caller inserts there, rather than adding a second step at each call site.
