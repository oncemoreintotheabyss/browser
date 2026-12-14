# Every inline box and every run of text counts toward line height

Section 10.8.1 gives an inline box with no glyphs a strut, and boxes with glyphs the A' and D' of each glyph.
Layout counts each inline box's own font's A' and D' whether it has text or not, and each text run's, which is what browsers do and what CSS Inline 3 says.
With one font per box the two readings agree.
