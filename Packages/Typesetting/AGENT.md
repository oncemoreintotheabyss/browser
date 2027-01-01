# Typesetting

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

Text, between style and paint: which installed font a CSS font request means, what that font measures, which glyphs a string becomes and where they go, where a paragraph may break, and how it falls into lines for a given width.
This is the one package that talks to CoreText for shaping and metrics.
The plan calls the component "Text" (E9); see Decisions for the name.

Not here: drawing glyphs (Raster), deciding what text a box contains or where a line box goes (Layout), CSS parsing or the cascade (Style), loading web fonts from data (the seam is described below), hyphenation, justification, vertical writing, ruby, text decoration painting, selection (but the word boundaries it selects by are here), and editing.

## Contract

Exposed to other packages, all `Sendable` plain data unless noted:

- Fonts: `FontRequest` (the computed `font-family`, `font-weight`, `font-style`, `font-stretch`, `font-size`), `FontFamily`, `GenericFontFamily`, `FontStyle`, `ResolvedFont`, `FontMetrics`.
- `FontResolver`: `resolve(_:) -> ResolvedFont?` and `metrics(of:) -> FontMetrics?`.
  Stateless and `Sendable`.
- Shaping: `TextShaper` (`shape(_:font:direction:) -> [ShapedRun]`, `shape(_:font:direction:features:)`, `metrics(of:)`), `FontFeature`, `ShapedRun`, `ShapedGlyph`, `TextDirection`.
  `ShapedRun.glyphRun(origin:color:)` gives the display list's `GlyphRun`.
- Words, for selecting one: `WordBoundaries.word(at:in:)`, the UTF-16 range of the word at an offset (or the white space, or the one character, when there is no word there).
- Every word of a text, for capitalizing each: `WordBoundaries.words(in:)`, by Unicode's default rules, which divide less than the words for selecting do.
- Measuring, what Layout depends on: the protocol `TextMeasuring` with `lines(of: Paragraph, availableWidth:) -> [TextLine]` and `metrics(of: FontRequest) -> FontMetrics?`.
  `TextMeasurer` conforms with the system's fonts, and remembers each paragraph it has measured, shared by its copies, so make one per page or document rather than per call; `FixedWidthTextMeasurer` is the fake for tests.
  Every conformer also has `minContentWidth(of:)` and `maxContentWidth(of:)`.
- `FontDaemon.ask(_:)`: the process's one lock around CoreText calls that wait on the system's font daemon (`CTFontCreateWithName`, `CTFontDescriptorCreateMatchingFontDescriptors`).
  Any package that makes such a call makes it inside `ask`, so no two are ever in flight at once (see Decisions).
- Paragraphs: `Paragraph` (`spans: [TextSpan]`, `inlineBoxes: [InlineBox]`, `style: ParagraphStyle`), `InlineBox` (`spans`, `startEdge`, `endEdge`, `direction`, and optional `whiteSpace`, `wordBreak`, `overflowWrap`, `lineBreak` that inherit when nil), `TextSpan` (text and `FontRequest`, or an `AtomicInline` in place of text; `letterSpacing`, `wordSpacing`, `tabSize`, `fontFeatures`), `TabSize`, `AtomicInline` (`width`, `ascent`, `descent`), `ParagraphStyle` (`direction`, `whiteSpace`, `wordBreak`, `overflowWrap`, `lineBreak`), `WhiteSpace`, `WordBreak`, `OverflowWrap`, `LineBreak`.
  Lines: `TextLine` (`range`, `runs`, `width`, `trailingWhitespaceWidth`, `ascent`, `descent`, `lineGap`, `endsWithForcedBreak`, `atomicInlines`, `inlineBoxFragments`), `LineRun` (`run`, `offset`, `spanIndex`, `bidiLevel`), `LineAtomicInline` (`atomicInline`, `spanIndex`, `offset`, `bidiLevel`), and `InlineBoxFragment` (`boxIndex`, `offset`, `width`, `includesLeftEdge`, `includesRightEdge`).

Consumed from other packages: `DisplayList` (`../DisplayList`), for `Font`, `FontSource`, `FontVariation`, `FontIdentifier`, `Point`, `Color`, `Glyph`, and `GlyphRun`.
A font is named here exactly as a display list names it.

Rules every consumer can rely on:

- Lengths are CSS pixels.
  `y` grows downward wherever a position has one.
- Every offset into text (`ShapedGlyph.cluster`, `ShapedRun.range`) is a UTF-16 code unit offset into the string that was passed in.
- Glyphs and runs are in drawing order, left to right, whatever direction the text reads in.
  Glyph positions are relative to their run's origin on the baseline, which is what `DisplayList.GlyphRun` wants.
- A `ShapedRun` has one font.
  Text that needed a fallback font comes back as several runs.
- A paragraph's text is its spans' texts joined.
  Every offset in a `TextLine` and its runs is into that joined text.
  The lines' ranges tile it in order; a line's range includes its hanging white space and the line feed that ended it, neither of which is in its runs.
- A line's runs are in drawing order; a run is drawn at the line's left edge plus `LineRun.offset`, on the baseline.
  Alignment, `text-indent`, and where the baseline goes are Layout's.
- A line's `ascent`, `descent`, and `lineGap` are the largest of its spans' first available fonts (not of fallback fonts).
  Applying `line-height` is Layout's.
- An atomic inline is one U+FFFC in the paragraph's text, so it has a UTF-16 offset like any character.
  It is drawn by Layout, at the line's left edge plus `LineAtomicInline.offset`; its width is in the line's `width`, and its ascent and descent are not in the line's (they are fonts' only; `vertical-align` is Layout's).
  Its span's font counts for nothing.
- An inline box's `startEdge` and `endEdge` are its margin, border, and padding summed, on its start and end sides by its own `direction`.
  The start edge takes width on the line with the box's first character, the end edge on the line with its last (hanging space included).
  A fragment's `offset` and `width` are of its margin box on the sides that have an edge and of its content on the sides that do not; Layout insets by the margins it knows to find the border box.
  Runs and atomic inlines are already placed clear of every edge.
  An empty box holds one span of empty text; a paragraph whose only content is empty boxes has one line, of range `0..<0`.
- The fake's numbers are fixed and may be asserted exactly: every character one em wide, ascent 0.8 em, descent 0.2 em, no line gap.
  Its font, `FixedWidth`, is drawn by nothing.
- No CoreText, CoreGraphics, or CoreFoundation type appears in the public API.
- A `ResolvedFont` only names faces that `CTFontCreateWithName` finds again under the same PostScript name, which is the test Raster applies before drawing a glyph run.
- Nothing is synthesized: a request for bold or italic that no installed face satisfies resolves to the nearest real face, and `ResolvedFont` says what that face is.

### Web fonts

Not loaded yet.
Two seams are in place.
`FontCatalog` (internal) is what `FontResolver` asks for the faces of a family; a catalog that knows `@font-face` rules goes in front of `SystemFontCatalog`.
`CoreTextFontFactory` (internal) is where a `FontSource.loaded` identifier will be looked up in a table of font data, as Raster's `FontResolver` already does.

## Conformance

Two Unicode algorithms have Unicode's own test files, three files in all, fetched by `script/bootstrap` with `fetch-suite` from [oncemoreintotheabyss/ucd](https://github.com/oncemoreintotheabyss/ucd), an unmodified mirror of the UCD, at the commit tagged `17.0.0`.
They sit in `Suites/ucd/ucd`, as in the UCD's own layout.
Each runs on ConformanceRunner (`Support/UnicodeRatchet.swift`), its cases named by their place in the file, with an expected-failure list in `Tests/ExpectedFailures/ucd/` that may only shrink (all three are empty, so none is committed):

- `BidiCharacterConformanceTests`: `BidiCharacterTest.txt`, resolved levels and visual order.
- `BidiTestConformanceTests`: `BidiTest.txt`, the same for sequences of bidi classes, each run as one character of that class, in every paragraph direction the line names.
- `LineBreakConformanceTests`: `LineBreakTest.txt`, where a line may and may not break.

When the fetched files' Unicode version is not the one the system's ICU implements, a case that fails is skipped instead, and the character tests require 99% to pass (`BidiTest.txt` names classes, not characters, so it does not depend on the version): the character properties come from ICU and differ by version.

All three run their whole file, so their upstream totals are what ran.
They report as `Unicode bidi` (both bidi files, one row) and `Unicode line breaking`; the revision is the mirror's commit.
How many pass is on [the conformance site's text page](https://oncemoreintotheabyss.github.io/browser/spec/text/).

**The text and font modules' web-platform-tests directories are counted as not run yet** (`WPTNotRunYetTests`, #908): `css/css-text`, `css/css-fonts`, `css/WOFF2`, and `css/css-size-adjust`, fetched whole by `script/bootstrap`.
The `parsing` folders of `css/css-fonts`, `css/css-size-adjust`, and `css/css-text` are left out (`styleFolders`): Style runs and reports them in rows of the same names.
Each is one row named after its directory ("wpt css-text"), with its spec's current level, reported as one record by WPTSubtests' `WPTDirectoryCases`: every reftest one skipped case, every testharness.js file its subtests.
The cases ported by hand into this package's tests stay counted as not run: they check the fake measurer, not a rendered page.

There is no upstream suite for font matching against an operating system's fonts.
The tests are instead:

- `FontFaceMatcherTests`: the style matching step of the CSS font matching algorithm on made-up families, with exact expectations.
- `FontResolverTests`: resolution against fonts that ship with every macOS and iOS (Helvetica, Times, Times New Roman, Courier, Apple Color Emoji), and that every generic family resolves to a face a rasterizer can find by name.
- `FontMetricsTests`: how metrics relate to each other and to the font size.
  Exact values differ between OS versions and are not asserted.
- `TextShaperTests`: glyph counts, clusters, monotonic positions, forced direction, and that shaped glyph identifiers are the font's own for those letters.
- `FontFallbackTests`: runs split where a fallback font takes over, the request's later families come before the system's, and for eleven scripts every run is in a font a rasterizer can find by name.
- `FixedWidthShaperTests` and `FixedWidthTextMeasurerTests`: paragraphs broken into lines with the fake, with exact widths, ranges, offsets, and levels: wrapping, hanging spaces, forced breaks, `pre`, `nowrap`, `overflow-wrap`, `word-break`, `line-break: anywhere`, both paragraph directions, and several spans.
- `DictionaryBreakTests`: Thai, Lao, Khmer, and Myanmar break between words, never inside a character, and not under `nowrap`.
- `TabSizeTests`: tab stops in spaces and pixels, the half-`ch` rule, a size of zero, and tabs in line fitting, with the fake, exact.
- `SpacingTests`: `letter-spacing` and `word-spacing` with the fake, exact: trimmed at line ends (web-platform-tests 81d7e265 `css/css-text/letter-spacing/letter-spacing-trim-end-001.html`), averaged between spans, counted when fitting, atomic inlines as one unit, invisible characters skipped, after bidi reordering.
- `BoxBreakingTests`: `white-space`, `word-break`, `overflow-wrap`, and `line-break` on inline boxes, and `white-space: break-spaces`, with the fake, exact; cases ported from web-platform-tests 81d7e265 `css/css-text/white-space/white-space-wrap-after-nowrap-001.html`, `break-spaces-003.html`, `-004.html`, `-007.html`, `-010.html`, and `css/css-text/line-breaking/line-breaking-009.html` to `-011.html` and `line-breaking-ic-001.html`.
- `InlineBoxTests`: inline box edges with the fake, exact: on one line, split across lines, nested, empty, after hanging space, split by bidi reordering (CSS Writing Modes 3 §2.4.5), and in both box directions.
- `AtomicInlineTests`: atomic inlines with the fake, exact; the line breaking cases are ported from web-platform-tests `css/css-text/line-breaking/line-breaking-atomic-*.html` and `line-breaking-replaced-*.html` at commit 81d7e265 (fetched by `script/bootstrap` into `Suites/wpt` as reading material; each test names its file).
- `TextMeasurerTests`: the same with real fonts, as relationships: lines tile the text, fit the width, need no more lines when wider, and carry the font's metrics.
- `ScriptResolverTests`: which script spaces, punctuation, and marks take.

## Next

What inline layout will ask for, most needed first:

1. `unicode-bidi` on inline boxes (`embed`, `isolate`, `bidi-override`, `isolate-override`, `plaintext`): bidi controls around a box's text, CSS Writing Modes 3 §2.4.2.
   Boxes are transparent to bidi now.
2. A line start offset for tab stops (`text-indent`, floats), `pre-wrap`'s conditional hanging before a forced break, and no letter spacing inside cursive scripts.
3. `font-kerning`, the language tag (`lang`) while shaping, and `box-decoration-break: clone`.
4. The system UI fonts, once `DisplayList.FontSource` can name them (see the generic families decision).

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
