# Offsets into text are UTF-16 code units

Clusters and ranges are `Int` UTF-16 offsets.
That is what CoreText reports, what the DOM and JavaScript count in, and it is plain data.
Rejected: `String.Index` (not meaningful apart from the one string instance, awkward across a package boundary); grapheme or scalar offsets (every consumer would convert back).
