# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Fixed a deadlock when the system UI font was made while the main thread waited for the font cache.
- Run Unicode's BidiTest.txt, all 770,241 cases of bidi classes, and report both Unicode test files with their upstream totals.
- Added system-ui and ui-sans-serif as the system UI font (San Francisco), at any weight, upright or italic.
- Added synthetic bold and oblique: fonts are marked when the family has no face of the weight or slant asked for.
- TextMeasurer keeps each paragraph's width-independent analysis, so measuring it again at another width does not shape it again.
- WordBoundaries finds the word at an offset in text, for selecting a word.
- The bidi and line breaking conformance tests write their counts for the repo's conformance report.
- Added dictionary word breaks for Thai, Lao, Khmer, and Myanmar (line breaking class SA), from CoreFoundation's word tokenizer.
- Added `TextSpan.fontFeatures` and `FontFeature` for `font-feature-settings`, and `TextShaper.shape(_:font:direction:features:)`. Letter spacing turns optional ligatures off unless the span's features turn them on.
- Added `TextSpan.tabSize` and `TabSize`: a preserved tab advances to the next tab stop, as CSS Text 3 §4.2 says, instead of CoreText's default stops.
- Added `TextSpan.letterSpacing` and `wordSpacing`: letter spacing goes half on each side of each character unit and not at the start or end of a line, as CSS Text 3 §7.2 says, and word spacing widens each word separator. Both count when lines are fitted.
- Added `white-space`, `word-break`, `overflow-wrap`, and `line-break` on `InlineBox`, inherited when not set; a break is decided by the box holding the space before it, or by the nearest common ancestor of the two characters, as CSS Text 3 §5.5 says. Added `WhiteSpace.breakSpaces`.
- Added inline boxes to paragraphs: `Paragraph.inlineBoxes` holds `InlineBox`es (a range of spans, start and end edge widths, and a direction) whose edges take width on the lines where the boxes start and end, and `TextLine.inlineBoxFragments` reports each box's `InlineBoxFragment`s on the line, with their edges assigned in visual order as CSS Writing Modes 3 §2.4.5 says, so Layout can draw backgrounds and borders.
- Added atomic inlines to paragraphs: `TextSpan(atomicInline:font:)` holds an `AtomicInline` (width, ascent, descent) that stands in the text as U+FFFC, is a neutral for the bidirectional algorithm, breaks by CSS Text's rule for atomic inlines, and comes back on `TextLine.atomicInlines` as `LineAtomicInline`s with their offsets and levels. `script/bootstrap` also fetches web-platform-tests `css/css-text` folders to port cases from.
- Fixed shaped runs of right-to-left text that ends in a space: CoreText hangs that space at a negative position, and every run's glyphs were shifted left by its width.
- Added `minContentWidth(of:)` and `maxContentWidth(of:)` to every `TextMeasuring`: a paragraph's intrinsic widths.
- Added paragraph layout and the measuring interface Layout depends on: `TextMeasuring` (`lines(of:availableWidth:)`, `metrics(of:)`), with `TextMeasurer` over CoreText and `FixedWidthTextMeasurer`, a fake with Ahem's metrics that is exact on every machine. A `Paragraph` of `TextSpan`s with a `ParagraphStyle` (`direction`, `white-space`, `word-break`, `overflow-wrap`, `line-break`) breaks into `TextLine`s of `LineRun`s: shaped runs placed in visual order, with the line's metrics. Itemization splits text by bidi level, script, and span.
- Added the Unicode Line Breaking Algorithm (UAX #14) over the system ICU's character properties: `LineBreakAnalysis` says where a line may, must, and must not break.
- Added the Unicode Bidirectional Algorithm (UAX #9) over the system ICU's character properties: `BidiParagraph` resolves embedding levels and `BidiLineOrder` applies the per-line rules. `script/bootstrap` fetches Unicode's `BidiCharacterTest.txt` and `LineBreakTest.txt`.
- Added shaping: `TextShaper` turns a string in one direction into `ShapedRun`s of `ShapedGlyph`s (glyph identifier, position, advance, cluster) with CoreText, and `ShapedRun.glyphRun(origin:color:)` converts a run to a display list glyph run.
- Added `FontMetrics` and `FontResolver.metrics(of:)`: ascent, descent, line gap, x-height, cap height, underline, units per em, and the `line-height: normal` rule.
- Added font resolution: `FontRequest`, `FontFamily`, `GenericFontFamily`, `FontStyle`, and `FontResolver`, which follows the CSS font matching algorithm over the installed fonts and answers with `ResolvedFont`.
- Generated the Typesetting package.
