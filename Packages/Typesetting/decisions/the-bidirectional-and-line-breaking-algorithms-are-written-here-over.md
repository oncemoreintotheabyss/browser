# The bidirectional and line breaking algorithms are written here, over ICU's character properties

`BidiParagraph` and `BidiLineOrder` (UAX #9) and `LineBreakAnalysis` (UAX #14) are this package's own code.
Only the character properties (Bidi_Class, paired brackets, Line_Break) come from the system's ICU through `u_charDirection` and `u_getIntPropertyValue` in `uchar.h`.
Rejected: ICU's `ubidi` and `ubrk`, which the macOS and iOS SDKs do not ship headers for (the SDK's `unicode/` folder has `uchar.h` but not `ubidi.h` or `ubrk.h`), so using them would mean declaring private interfaces by hand.
Rejected: CoreText's own bidi and `CTTypesetter`'s line breaks, which cannot be told CSS's `white-space`, `word-break`, `overflow-wrap`, or `line-break`, and which report neither levels per character nor break opportunities.
Owning the algorithms also means CSS's tailorings sit on top of an untailored, conformance-tested core.

Rule LB1 resolves AI, SG, and XX to AL, SA to AL (CM for a mark), and CJ to NS, the defaults the conformance file assumes.
The one tailoring the core offers is CJ as ID (`LineBreakUnitBuilder.treatsConditionalStartersAsNonstarters`), which CSS's `line-break: normal` and `loose` want.
SA (Thai, Lao, Khmer, Myanmar) gets its word breaks on top, from a dictionary (see the dictionary breaks decision).
