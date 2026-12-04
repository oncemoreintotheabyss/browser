# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added the Unicode Line Breaking Algorithm (UAX #14) over the system ICU's character properties: `LineBreakAnalysis` says where a line may, must, and must not break.
- Added the Unicode Bidirectional Algorithm (UAX #9) over the system ICU's character properties: `BidiParagraph` resolves embedding levels and `BidiLineOrder` applies the per-line rules. `script/bootstrap` fetches Unicode's `BidiCharacterTest.txt` and `LineBreakTest.txt`.
- Added shaping: `TextShaper` turns a string in one direction into `ShapedRun`s of `ShapedGlyph`s (glyph identifier, position, advance, cluster) with CoreText, and `ShapedRun.glyphRun(origin:color:)` converts a run to a display list glyph run.
- Added `FontMetrics` and `FontResolver.metrics(of:)`: ascent, descent, line gap, x-height, cap height, underline, units per em, and the `line-height: normal` rule.
- Added font resolution: `FontRequest`, `FontFamily`, `GenericFontFamily`, `FontStyle`, and `FontResolver`, which follows the CSS font matching algorithm over the installed fonts and answers with `ResolvedFont`.
- Generated the Typesetting package.
