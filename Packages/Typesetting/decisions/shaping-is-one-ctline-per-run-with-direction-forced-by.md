# Shaping is one `CTLine` per run, with direction forced by an override

`TextShaper.shape` makes an attributed string with two attributes, the font and `kCTWritingDirectionAttributeName` set to an override of the requested direction, and reads the glyph runs of the `CTLine` made from it.
The override is what makes "one direction" true: without it CoreText runs the bidirectional algorithm itself, and its answer and this package's own (which Layout needs as levels, per character) would have to agree by luck.
Rejected: `CTTypesetter` over the whole paragraph, which also breaks lines, but by CoreText's rules and not CSS's.
Rejected: `CTFontGetGlyphsForCharacters` plus advances, as the display list's fixture was made: no ligatures, kerning, mark positioning, or complex scripts.

Known limits: a run is shaped without its neighbors, so Arabic joining does not carry across a run boundary that falls inside a word (it does not in practice: runs split at direction and script changes); no `font-kerning` or language tag yet (each is one more attribute on the string).
Letter spacing, word spacing, and tab stops are applied after shaping (see their decisions); feature settings go on the font (see the `font-feature-settings` decision).

Found the hard way: the glyph runs of a `CTLine` come in drawing order, but the line does not always start at zero.
CoreText hangs the trailing white space of a right-to-left line to the left of it, at a negative position, so `CoreTextRunReader` starts its pen at the first glyph's position, not at zero.
`TextShaperTests.rightToLeftTextEndingInASpaceStartsAtItsOrigin` holds that line.
Seen on macOS 27.2, with Helvetica and with Times falling back to a Hebrew font.
