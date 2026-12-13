# Typesetting

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

Text, between style and paint: which installed font a CSS font request means, what that font measures, which glyphs a string becomes and where they go, where a paragraph may break, and how it falls into lines for a given width. This is the one package that talks to CoreText for shaping and metrics. The plan calls the component "Text" (E9); see Decisions for the name.

Not here: drawing glyphs (Raster), deciding what text a box contains or where a line box goes (Layout), CSS parsing or the cascade (Style), loading web fonts from data (the seam is described below), hyphenation, justification, vertical writing, ruby, text decoration painting, selection (but the word boundaries it selects by are here), and editing.

## Contract

Exposed to other packages, all `Sendable` plain data unless noted:

- Fonts: `FontRequest` (the computed `font-family`, `font-weight`, `font-style`, `font-stretch`, `font-size`), `FontFamily`, `GenericFontFamily`, `FontStyle`, `ResolvedFont`, `FontMetrics`.
- `FontResolver`: `resolve(_:) -> ResolvedFont?` and `metrics(of:) -> FontMetrics?`. Stateless and `Sendable`.
- Shaping: `TextShaper` (`shape(_:font:direction:) -> [ShapedRun]`, `shape(_:font:direction:features:)`, `metrics(of:)`), `FontFeature`, `ShapedRun`, `ShapedGlyph`, `TextDirection`. `ShapedRun.glyphRun(origin:color:)` gives the display list's `GlyphRun`.
- Words, for selecting one: `WordBoundaries.word(at:in:)`, the UTF-16 range of the word at an offset (or the white space, or the one character, when there is no word there).
- Measuring, what Layout depends on: the protocol `TextMeasuring` with `lines(of: Paragraph, availableWidth:) -> [TextLine]` and `metrics(of: FontRequest) -> FontMetrics?`. `TextMeasurer` conforms with the system's fonts, and remembers each paragraph it has measured, shared by its copies, so make one per page or document rather than per call; `FixedWidthTextMeasurer` is the fake for tests. Every conformer also has `minContentWidth(of:)` and `maxContentWidth(of:)`.
- Paragraphs: `Paragraph` (`spans: [TextSpan]`, `inlineBoxes: [InlineBox]`, `style: ParagraphStyle`), `InlineBox` (`spans`, `startEdge`, `endEdge`, `direction`, and optional `whiteSpace`, `wordBreak`, `overflowWrap`, `lineBreak` that inherit when nil), `TextSpan` (text and `FontRequest`, or an `AtomicInline` in place of text; `letterSpacing`, `wordSpacing`, `tabSize`, `fontFeatures`), `TabSize`, `AtomicInline` (`width`, `ascent`, `descent`), `ParagraphStyle` (`direction`, `whiteSpace`, `wordBreak`, `overflowWrap`, `lineBreak`), `WhiteSpace`, `WordBreak`, `OverflowWrap`, `LineBreak`. Lines: `TextLine` (`range`, `runs`, `width`, `trailingWhitespaceWidth`, `ascent`, `descent`, `lineGap`, `endsWithForcedBreak`, `atomicInlines`, `inlineBoxFragments`), `LineRun` (`run`, `offset`, `spanIndex`, `bidiLevel`), `LineAtomicInline` (`atomicInline`, `spanIndex`, `offset`, `bidiLevel`), and `InlineBoxFragment` (`boxIndex`, `offset`, `width`, `includesLeftEdge`, `includesRightEdge`).

Consumed from other packages: `DisplayList` (`../DisplayList`), for `Font`, `FontSource`, `FontVariation`, `FontIdentifier`, `Point`, `Color`, `Glyph`, and `GlyphRun`. A font is named here exactly as a display list names it.

Rules every consumer can rely on:

- Lengths are CSS pixels. `y` grows downward wherever a position has one.
- Every offset into text (`ShapedGlyph.cluster`, `ShapedRun.range`) is a UTF-16 code unit offset into the string that was passed in.
- Glyphs and runs are in drawing order, left to right, whatever direction the text reads in. Glyph positions are relative to their run's origin on the baseline, which is what `DisplayList.GlyphRun` wants.
- A `ShapedRun` has one font. Text that needed a fallback font comes back as several runs.
- A paragraph's text is its spans' texts joined. Every offset in a `TextLine` and its runs is into that joined text. The lines' ranges tile it in order; a line's range includes its hanging white space and the line feed that ended it, neither of which is in its runs.
- A line's runs are in drawing order; a run is drawn at the line's left edge plus `LineRun.offset`, on the baseline. Alignment, `text-indent`, and where the baseline goes are Layout's.
- A line's `ascent`, `descent`, and `lineGap` are the largest of its spans' first available fonts (not of fallback fonts). Applying `line-height` is Layout's.
- An atomic inline is one U+FFFC in the paragraph's text, so it has a UTF-16 offset like any character. It is drawn by Layout, at the line's left edge plus `LineAtomicInline.offset`; its width is in the line's `width`, and its ascent and descent are not in the line's (they are fonts' only; `vertical-align` is Layout's). Its span's font counts for nothing.
- An inline box's `startEdge` and `endEdge` are its margin, border, and padding summed, on its start and end sides by its own `direction`. The start edge takes width on the line with the box's first character, the end edge on the line with its last (hanging space included). A fragment's `offset` and `width` are of its margin box on the sides that have an edge and of its content on the sides that do not; Layout insets by the margins it knows to find the border box. Runs and atomic inlines are already placed clear of every edge. An empty box holds one span of empty text; a paragraph whose only content is empty boxes has one line, of range `0..<0`.
- The fake's numbers are fixed and may be asserted exactly: every character one em wide, ascent 0.8 em, descent 0.2 em, no line gap. Its font, `FixedWidth`, is drawn by nothing.
- No CoreText, CoreGraphics, or CoreFoundation type appears in the public API.
- A `ResolvedFont` only names faces that `CTFontCreateWithName` finds again under the same PostScript name, which is the test Raster applies before drawing a glyph run.
- Nothing is synthesized: a request for bold or italic that no installed face satisfies resolves to the nearest real face, and `ResolvedFont` says what that face is.

### Web fonts

Not loaded yet. Two seams are in place. `FontCatalog` (internal) is what `FontResolver` asks for the faces of a family; a catalog that knows `@font-face` rules goes in front of `SystemFontCatalog`. `CoreTextFontFactory` (internal) is where a `FontSource.loaded` identifier will be looked up in a table of font data, as Raster's `FontResolver` already does.

## Conformance

Two Unicode algorithms have Unicode's own test files, three files in all, fetched by `script/bootstrap` with `fetch-suite` from [oncemoreintotheabyss/ucd](https://github.com/oncemoreintotheabyss/ucd), an unmodified mirror of the UCD, at the commit tagged `17.0.0`. They sit in `Suites/ucd/ucd`, as in the UCD's own layout. Each runs on ConformanceRunner (`Support/UnicodeRatchet.swift`), its cases named by their place in the file, with an expected-failure list in `Tests/ExpectedFailures/ucd/` that may only shrink (all three are empty, so none is committed):

- `BidiCharacterConformanceTests`: `BidiCharacterTest.txt`, resolved levels and visual order.
- `BidiTestConformanceTests`: `BidiTest.txt`, the same for sequences of bidi classes, each run as one character of that class, in every paragraph direction the line names.
- `LineBreakConformanceTests`: `LineBreakTest.txt`, where a line may and may not break.

When the fetched files' Unicode version is not the one the system's ICU implements, a case that fails is skipped instead, and the character tests require 99% to pass (`BidiTest.txt` names classes, not characters, so it does not depend on the version): the character properties come from ICU and differ by version.

All three run their whole file, so their upstream totals are what ran. They report as `Unicode bidi` (both bidi files, one row) and `Unicode line breaking`; the revision is the mirror's commit. How many pass is on [the conformance site's text page](https://oncemoreintotheabyss.github.io/browser/spec/text/).

There is no upstream suite for font matching against an operating system's fonts. The tests are instead:

- `FontFaceMatcherTests`: the style matching step of the CSS font matching algorithm on made-up families, with exact expectations.
- `FontResolverTests`: resolution against fonts that ship with every macOS and iOS (Helvetica, Times, Times New Roman, Courier, Apple Color Emoji), and that every generic family resolves to a face a rasterizer can find by name.
- `FontMetricsTests`: how metrics relate to each other and to the font size. Exact values differ between OS versions and are not asserted.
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

1. `unicode-bidi` on inline boxes (`embed`, `isolate`, `bidi-override`, `isolate-override`, `plaintext`): bidi controls around a box's text, CSS Writing Modes 3 §2.4.2. Boxes are transparent to bidi now.
2. A line start offset for tab stops (`text-indent`, floats), `pre-wrap`'s conditional hanging before a forced break, and no letter spacing inside cursive scripts.
3. `font-kerning`, the language tag (`lang`) while shaping, and `box-decoration-break: clone`.
4. The system UI fonts, once `DisplayList.FontSource` can name them (see the generic families decision).

## Decisions

Newest first. What was chosen, what was rejected, and why.

### Bold and oblique are synthesized when the family lacks them

`FontResolver` marks each face it chooses with `DisplayList.Font.syntheticBold` when a weight of 600 or more was asked for and the face is lighter than 600, and with `syntheticOblique` when italic or oblique was asked for and the face is upright; the rasterizer thickens or slants the glyphs. Advances are not changed, so measuring and drawing agree. The marks are on the requested fonts, so runs shaped in them keep them; a system fallback font CoreText picks for a missing character gets none. The system UI font is never marked: its weight is a variation and its italic a trait, so it has every weight and slant. Rejected: CoreText's own synthetic traits (`CTFontCreateCopyWithSymbolicTraits` fails for a face without the trait, and a font would then mean different glyph outlines to different consumers). `font-synthesis` is not in the computed style, so synthesis is always allowed, its initial value.

### A measurer keeps each paragraph's width-independent analysis

`ParagraphTypesetter` is split in two: `analysis(of:)` does what does not depend on the width (fonts, bidi levels, items, shaping each item whole, advances, inline boxes, breaking styles, break opportunities) into a plain-data `ParagraphAnalysis`, and `lines(of:availableWidth:)` fits and builds lines from it with a `ShapingSession` seeded with the items already shaped. `TextMeasurer` keeps analyses in a `ParagraphAnalysisCache` keyed by the `Paragraph`, behind a `Mutex`, emptied at 4,096 paragraphs. Measured with SwiftEngine's `ResizeBenchmark` (`long.html`, 137 KB, 661 paragraphs, 900 wide, release): line breaking went from 100 to 148 ms a layout to 37 ms at a new width with a warm measurer, layout from 158 ms to 91 ms, and a whole render (style, layout, paint) from 194 ms to 125 ms. A fresh measurer gains too (layout 103 ms), because Layout measures a paragraph for its intrinsic widths and then for its lines. The fake keeps no cache, so tests see every call do the whole work. Rejected: caching whole `[TextLine]` results by width (a resize changes the width every time); a process-wide cache (a measurer's lifetime is the page's, which bounds what it keeps); holding the lock while analyzing (two threads asking for the same new paragraph may both make it, which is cheaper than serializing all shaping).

### Words for selection come from CoreFoundation's tokenizer

`WordBoundaries.word(at:in:)` asks `CFStringTokenizer` (`kCFStringTokenizerUnitWord`) for the token at the offset, or at the one before it so that a point at a word's end still finds the word; it follows UAX #29 and uses the system's dictionaries for scripts without spaces, the same tokenizer `DictionaryWordBreaks` uses. Outside words it gives the run of white space, or one grapheme cluster (punctuation), which is what double-clicking does in browsers. Rejected: a UAX #29 implementation of our own (Unicode's `WordBreakTest.txt` would be its suite, but dictionary scripts would still need the system) and Foundation's `enumerateSubstrings(options: .byWords)` (the same tokenizer behind an `NSString` API, without a way to ask for one offset). Selection itself is not here: the caller maps the range back to the DOM.

### Thai, Lao, Khmer, and Myanmar break at words from CoreFoundation's tokenizer

Inside each run of line breaking class SA, `DictionaryWordBreaks` asks `CFStringTokenizer` (`kCFStringTokenizerUnitWord`, declared in the SDK's public `CFStringTokenizer.h`) for word boundaries, and `BreakOpportunityFinder` allows a break at each one that starts a character, before `white-space` and the rest are applied (so `nowrap` still holds). The tokenizer uses the system's dictionaries; on macOS 27.2 it splits all four scripts into words. The untailored algorithm still resolves SA to AL, so the conformance file is untouched. Rejected: ICU's `ubrk` dictionary break iterator (no public header in the SDK, as for the rest of ICU's iterators); a break between every pair of letters, which CSS Text 3 §5.5 allows only when the UA cannot find words. Because word lists are the system's, `DictionaryBreakTests` uses common words and the fake, not exact sentences in rare vocabulary.

### `font-feature-settings` goes on the span and onto a copy of the font

`TextSpan.fontFeatures` is a list of `FontFeature`s (OpenType tag and value). `TextShaper.shape(_:font:direction:features:)` makes a copy of the cached `CTFont` with `kCTFontFeatureSettingsAttribute` in the simplified tag-and-value form the header documents (`CTFontDescriptor.h`: "An OpenType setting can be either an array pair of tag string and value number"), where "the last setting in the list will take precedence". A span with letter spacing gets `liga`, `clig`, `dlig`, and `hlig` off first, then its own settings, so `font-feature-settings` wins as CSS Text 3 §7.2 says. Fallback fonts take their defaults. Rejected: features on `FontRequest` (they do not change which face is chosen, and every request is a cache key for resolution); caching feature copies of fonts (the copy is cheap next to shaping, and only spans with settings pay it). The fake has no features, so settings change nothing there; that is the one item it does not model, because nothing about its glyphs could change.

### A tab is an item of its own, measured where it lands

`TextSpan.tabSize` (`TabSize.spaces` or `.length`, default eight spaces) sets the stops of the span's tabs, by CSS Text 3 §4.2 (`TabStops`): the next multiple of the size, or the one after when the next is nearer than half the advance of "0"; zero draws nothing. A tab is its own item, so that its shaped advance (CoreText's default stops) is never used: placing a line sets the position after a tab to its stop, and draws no glyph for it. Fitting measures a line with tabs piece by piece between them (`LineFitter.width(of:)`). Letter spacing restarts after a tab, so text after a tab starts on the stop. Known limits: stops are measured from the line's left edge, so `text-indent` or a float that moves the line moves the stops, and a right-to-left line measures from the left; the space advance is the tab's own font's, not the block container's, as the spec asks.

### Letter spacing is CSS Text 3's current model: half on each side, none at line ends

`TextSpan.letterSpacing` and `wordSpacing` are per span, because they are inherited text properties and a span is a text node's text. Letter spacing follows the current CSS Text 3 §7.2: half on each side of each typographic character unit, nothing at the start or end of a line, the average between units of two spacings, inserted after bidi reordering (`LetterSpacing`, applied by `LinePlacer` in visual order). A unit is a shaped cluster or an atomic inline; adjacent atomic inlines are one unit; default-ignorable characters are none. Rejected: the older model, which every browser shipped for years, of adding the whole spacing after every character including the last: the spec moved away from it, and web-platform-tests (`letter-spacing-trim-end-*`, `letter-spacing-trim-start-*`) test the new one. The room between two units goes where the second unit is placed, after any inline box edge between them, so it is inside the box that the second unit is in.

Fitting counts letter spacing in text order (`AdvanceTable` charges each unit the gap to the unit before it and drops the first unit's), which equals the placed width except where bidi reordering puts units of different spacings side by side in another order. Word spacing is added to each word separator's advance as soon as a run is shaped (`WordSpacing`), half on each side, so fitting and placing see the same widths. Not done: suppressing letter spacing in cursive scripts (CSS Text 3 §7.2.1 asks for it; Arabic gets gaps between joined letters for now).

### Line breaking properties are set on inline boxes and inherited

`InlineBox` has optional `whiteSpace`, `wordBreak`, `overflowWrap`, and `lineBreak`; nil inherits from the enclosing box, and outermost boxes from `ParagraphStyle`. Text takes its innermost box's values (`BreakingStyles`). This is where CSS puts them: they apply to inline boxes, and a text node has no style of its own but its parent's. Rejected: the same properties on `TextSpan` (two places to say one thing, and the nearest common ancestor of two spans, which CSS Text 3 §5.5 asks for, would still need the boxes).

Which box decides at a break, by CSS Text 3 §5.5: after a space or tab, the box that holds it; between two other characters, their nearest common ancestor (the innermost box holding both spans, or the paragraph). The spec leaves which box's `line-break`, `word-break`, and `overflow-wrap` decide at a boundary undefined; here `word-break` and `line-break: strict` act per character (they change a character's class), and `line-break: anywhere` and `overflow-wrap` take the nearest common ancestor's, like `white-space`. Whether a trailing space hangs is the space's own box's `white-space`.

`white-space: break-spaces` is a new `WhiteSpace` case: a break after every space and tab, even between two (but not before a forced break), and spaces and tabs never hang. Adding a case to a public enum would break an exhaustive `switch` elsewhere; Layout has none over this type (checked on main). Rejected: switching to CSS Text 4's longhands (`white-space-collapse` and `text-wrap-mode`): collapsing is the caller's, so only wrapping and hanging matter here, which this enum already says; the `WhiteSpace` doc gives the mapping. Not done: `pre-wrap`'s conditional hanging before a forced break (spaces hang unconditionally), and other space separators (U+3000 and the like) hanging.

### Inline boxes are span ranges with two edge widths, and lines report their fragments

`Paragraph.inlineBoxes` lists boxes as ranges of span indices with a start and an end edge width (margin, border, and padding summed) and the box's `direction`. Nesting is read from the ranges; equal ranges nest in list order, parents first. An empty box is given one span of empty text, so that it has a place in the text and an unambiguous parent: with bare empty ranges, a box between spans 3 and 4 could be the last child of a box ending at 4 or a sibling after it. Rejected: open and close markers in the span list (not additive, and every consumer would have to balance them); parent indices (the ranges already say it); edge widths on `TextSpan` (a box spans several spans, and its end edge belongs on its last span's line, not on every span's).

Typesetting takes the summed widths, not margin, border, and padding apart, because it only needs room; Layout knows the parts and draws them. The edges are the box's start and end by its own `direction`, as CSS 2 §8.6 says ("When the element's 'direction' property is 'ltr', the left-most generated box of the first line box in which the element appears has the left margin..."). CSS Writing Modes 3 §2.4.5's example speaks of the parent's direction; we follow CSS 2, where the margin that is the start is the box's own, and Layout can pass the parent's direction if that turns out to be what browsers do.

Where an edge falls: CSS Text 3 §5.5 puts a break at a box's start or end "immediately before/after the box (at its margin edge)", and inline box boundaries add no break opportunities. So the start edge rides with the box's first character and the end edge with its last, and each is charged to that character's position (`InlineBoxTree.edgeWidth(ofLine:)`, a prefix sum) when a line is fitted. A box whose last character is a hanging space keeps its end edge on that line, in `width`, after the content: the space hangs, the padding does not. Rejected: charging edges to the advance table (they would vanish with hanging white space and be counted in `trailingWhitespaceWidth`).

Placing a line: its items, plus an empty piece for each box whose edge is on the line but that has nothing else there (an empty box, or a box whose only character on the line hangs), are put in visual order by their levels (an empty piece takes the level of the character before it on the line). Then `LinePlacer` walks them left to right; a fragment is a run of adjacent pieces in the box, so bidi reordering can split a box into several fragments on one line, and the left- and right-most get the edges by CSS Writing Modes 3 §2.4.5. Rejected: zero-width open and close markers ordered by the bidi algorithm with the text (as LayoutNG does): their place would follow the levels of neighboring text, not the left-most and right-most rule the specs state. `unicode-bidi` other than `normal` on an inline box (embed, isolate, override) is not supported yet: boxes are transparent to the bidi algorithm. `box-decoration-break: clone` is not supported either.

### An atomic inline is a span that stands as U+FFFC

`TextSpan(atomicInline:font:)` makes a span whose text is one U+FFFC OBJECT REPLACEMENT CHARACTER, whatever `text` is later set to. Everything that works on text then works on it unchanged: offsets, the lines' tiling, itemization (it is its own span, so its own item), and the bidirectional algorithm, where U+FFFC is a neutral (Bidi_Class ON), which is what CSS Writing Modes 3 §2.4.3 asks of atomic inlines. Rejected: a separate list of objects at text positions (two kinds of position to keep in step), and a new case of a content enum on `TextSpan` (not additive: Layout is written against `TextSpan(text:font:)` now).

Breaking around it is CSS Text 3 §5.5's rule, not Unicode's: a break is allowed before and after every atomic inline, even next to U+00A0 or punctuation that UAX #14 would keep (rules LB13 to LB19), but never next to other glue (GL), a word joiner (WJ), a zero width joiner, or a combining mark. It is `LineBreakRules.atomicInlineRule`, after rules LB4 to LB8a (CSS keeps "no break before a space"), and fires only for units marked atomic, so the conformance file is untouched. Combining marks do not attach to an atomic inline (rule LB9 would make them part of it): a mark after one is its own unit, and the rule keeps the break away from it, as web-platform-tests `line-breaking-atomic-017.html` expects (no break between the object and U+034F, nor between U+034F and the next letter). Rejected: breaking it as an ideograph (ID), as the earlier plan said: then `img:` and `(img` could not break, and web-platform-tests `line-breaking-atomic-009.html` says `img:` does.

Its width is charged to its character in `AdvanceTable`, so fitting needs nothing new; it is never shaped. A line's `ascent` and `descent` stay the fonts' only, and a line holding nothing but atomic inlines reports zero for both: aligning the object (`vertical-align`) and the strut are Layout's, and an object's own ascent would be wrong for every value but `baseline`.

### Layout measures through a protocol, and the fake ships in the package

`TextMeasuring` is a protocol with two requirements, so that Layout's tests run against `FixedWidthTextMeasurer` and never depend on which fonts a machine has, and so that Layout does not need to know CoreText exists. The fake is public and lives in the library, not in a test target, because other packages' tests need it and a test target cannot be depended on. It runs the same paragraph code as the real one (bidi, line breaking, fitting) behind two internal seams, `FontResolving` and `RunShaping`; only fonts and shaping are arithmetic. Its numbers are the Ahem test font's (every glyph one em square, ascent 0.8 em), which web-platform-tests already uses for exactly this reason, so expectations written against it read the way layout tests elsewhere do. Rejected: a fake per consuming package (each would differ, and none would break lines the real way); a configurable advance per character (no test has needed it yet).

### A paragraph is spans with one style, and lines are fitted first-fit

`Paragraph` is the text of one inline formatting context as spans, each with its own `FontRequest`, and one `ParagraphStyle` for all of it. CSS lets `white-space`, `word-break`, and the rest differ per inline box; one style per paragraph is what block-level text needs first, and per-span styles can be added to `TextSpan` without changing the shape of the output. Collapsing white space is the caller's: the text is taken as already collapsed, and a line feed still in it always forces a break, which is also how to write `<br>`.

Lines are chosen first-fit: each line takes everything up to the last break opportunity that fits. Widths for that come from shaping each item whole once (`AdvanceTable`, charging each cluster's advance to its first code unit), and each line is then shaped again from its own items, so a line that ends inside an item gets that item's halves shaped apart. Spaces and tabs at the end of a line hang (not counted in `width`, reported as `trailingWhitespaceWidth`) except in `white-space: pre`. Rejected: Knuth–Plass optimal breaking (no browser does it for `text-wrap: wrap`); `CTTypesetterSuggestLineBreak` (CoreText's opportunities, not CSS's).

Itemization splits at bidi level, span, and script changes. A character of no script of its own (Common or Inherited: spaces, punctuation, digits, marks) takes the script before it, or the first after it at the start. Rejected: matching paired punctuation to its opening script as UAX #24's informative extension describes; a space between Hebrew and Latin text may therefore be its own run, which costs nothing visible.

### The bidirectional and line breaking algorithms are written here, over ICU's character properties

`BidiParagraph` and `BidiLineOrder` (UAX #9) and `LineBreakAnalysis` (UAX #14) are this package's own code. Only the character properties (Bidi_Class, paired brackets, Line_Break) come from the system's ICU through `u_charDirection` and `u_getIntPropertyValue` in `uchar.h`. Rejected: ICU's `ubidi` and `ubrk`, which the macOS and iOS SDKs do not ship headers for (the SDK's `unicode/` folder has `uchar.h` but not `ubidi.h` or `ubrk.h`), so using them would mean declaring private interfaces by hand. Rejected: CoreText's own bidi and `CTTypesetter`'s line breaks, which cannot be told CSS's `white-space`, `word-break`, `overflow-wrap`, or `line-break`, and which report neither levels per character nor break opportunities. Owning the algorithms also means CSS's tailorings sit on top of an untailored, conformance-tested core.

Rule LB1 resolves AI, SG, and XX to AL, SA to AL (CM for a mark), and CJ to NS, the defaults the conformance file assumes. The one tailoring the core offers is CJ as ID (`LineBreakUnitBuilder.treatsConditionalStartersAsNonstarters`), which CSS's `line-break: normal` and `loose` want. SA (Thai, Lao, Khmer, Myanmar) gets its word breaks on top, from a dictionary (see the dictionary breaks decision).

### A fallback font is named by its PostScript name, even when Raster cannot find it

When CoreText falls back to a font outside the request, the run's `Font` is made from that CoreText font: PostScript name, size, and variation axes. On macOS 27.2, shaping from Helvetica, every script tested (Hebrew, Arabic, Japanese, Chinese, Korean, Cyrillic, Greek, Devanagari, Thai, emoji, mathematical operators) falls back to a publicly named font, and `FontFallbackTests` holds that line. Should CoreText ever fall back to a private face (a name starting with a dot), the run still carries that name, and Raster, by its contract, draws nothing for it. Rejected: replacing such a run with one in a public font, which means doing fallback by hand for exactly the cases CoreText knows best. The fix belongs in `DisplayList.FontSource` (see the generic families decision).

A run in a font the request named gets the request's own `Font` value back, matched by PostScript name, so a font loaded from data will keep its `FontSource.loaded` identifier.

### Shaping is one `CTLine` per run, with direction forced by an override

`TextShaper.shape` makes an attributed string with two attributes, the font and `kCTWritingDirectionAttributeName` set to an override of the requested direction, and reads the glyph runs of the `CTLine` made from it. The override is what makes "one direction" true: without it CoreText runs the bidirectional algorithm itself, and its answer and this package's own (which Layout needs as levels, per character) would have to agree by luck. Rejected: `CTTypesetter` over the whole paragraph, which also breaks lines, but by CoreText's rules and not CSS's. Rejected: `CTFontGetGlyphsForCharacters` plus advances, as the display list's fixture was made: no ligatures, kerning, mark positioning, or complex scripts.

Known limits: a run is shaped without its neighbors, so Arabic joining does not carry across a run boundary that falls inside a word (it does not in practice: runs split at direction and script changes); no `font-kerning` or language tag yet (each is one more attribute on the string). Letter spacing, word spacing, and tab stops are applied after shaping (see their decisions); feature settings go on the font (see the `font-feature-settings` decision).

Found the hard way: the glyph runs of a `CTLine` come in drawing order, but the line does not always start at zero. CoreText hangs the trailing white space of a right-to-left line to the left of it, at a negative position, so `CoreTextRunReader` starts its pen at the first glyph's position, not at zero. `TextShaperTests.rightToLeftTextEndingInASpaceStartsAtItsOrigin` holds that line. Seen on macOS 27.2, with Helvetica and with Times falling back to a Hebrew font.

### Offsets into text are UTF-16 code units

Clusters and ranges are `Int` UTF-16 offsets. That is what CoreText reports, what the DOM and JavaScript count in, and it is plain data. Rejected: `String.Index` (not meaningful apart from the one string instance, awkward across a package boundary); grapheme or scalar offsets (every consumer would convert back).

### CoreText objects never leave the package

`CTFont`, `CTLine`, and `CTRun` are internal. The public API is plain `Sendable` values, so Layout can hold shaped text in a layout tree, compare it in tests, and pass it between tasks. Rejected: an opaque handle wrapping a `CTLine` for Paint to draw with `CTLineDraw`: the display list is the contract with Raster, and it is glyphs, not CoreText objects. The cost is that a `CTFont` is found again from its plain-data name on each shape; `CoreTextFontCache` keeps one per resolved font for the life of the process (emptied at 512 entries).

### Font catalog queries are serialized and remembered

`SystemFontCatalog` holds one process-wide lock around `CTFontDescriptorCreateMatchingFontDescriptors` and keeps each family's faces for the life of the process. Found the hard way: that call waits on a reply from the system's font daemon, and with several in flight at once from one process (Swift Testing runs tests in parallel) the replies stop coming and every caller hangs forever. Seen on macOS 27.2. Known limit: a font installed while the process runs is not seen. Add invalidation on `kCTFontManagerRegisteredFontsChangedNotification` when the browser can install fonts.

### `line-height: normal` is ascent plus descent plus line gap, unrounded

CSS asks only for a reasonable value based on the font. `FontMetrics.normalLineHeight` adds the three numbers CoreText reports. Not done: WebKit rounds each of the three to whole pixels, and adds 15% to the ascent of Times, Helvetica, and Courier to match what those fonts measured in classic Mac OS. Layout will want both when it is compared with WebKit pixel for pixel; rounding is layout's call, and the 15% rule belongs here when that comparison starts.

### Font matching is implemented here; CoreText lists the faces

The CSS algorithm's style matching (stretch, then style, then weight, with its direction rules) is `FontFaceMatcher`, written out and tested with exact numbers. CoreText supplies only the list of a family's faces and their traits. Rejected: asking `CTFontDescriptorCreateMatchingFontDescriptor` for a family plus weight and slant traits. Its tie-breaking is not CSS's (a request for 500 with only 400 and 700 installed must pick 400; CoreText's nearest-trait match is not documented to) and it cannot be tested without knowing a machine's fonts.

Where CoreText is relied on instead of the algorithm:

- Family lookup. A family name is matched by CoreText, without regard to case. CSS's rule that localized family names also match is whatever CoreText does.
- Traits. A face's weight is CoreText's normalized weight trait mapped to the CSS scale (`CoreTextTraitScale`), not the font's `OS/2` weight class: some system fonts have no `OS/2` table (Courier) or report 400 for every named instance (San Francisco, New York).
- Italic and oblique are one thing. CoreText has a single italic trait, so `italic` and `oblique` both prefer any slanted face.
- Per-character fallback (steps 5 to 7 of the algorithm: the next family that has the character, then system fallback) happens while shaping, by CoreText's cascade, with the request's later families at the front of the cascade list.
- Not implemented: `font-variation-settings` and matching against a variable font's axis ranges (a variable face is matched through its named instances), `font-synthesis`, `unicode-range`, `font-size-adjust`, and `font-language-override`.

### Generic families are a list of public families, Safari's defaults first

`GenericFontFamily.candidateFamilyNames` gives each generic family an ordered list; the first that is installed is used. `serif` is Times, `sans-serif` Helvetica, `monospace` Courier, `cursive` Apple Chancery (Snell Roundhand on iOS), `fantasy` Papyrus, as in Safari, so that a page drawn here and by the WebKit oracle starts from the same faces. `math` is STIX Two Math and `emoji` is Apple Color Emoji. A request that names nothing installed gets `serif`.

`system-ui` and `ui-sans-serif` are San Francisco itself: `DisplayList.FontSource.systemUI(isItalic:)`, made with `CTFontCreateUIFontForLanguage(.system)` (its PostScript name, `.SFNS-Regular`, is private and `CTFontCreateWithName` refuses it), the requested weight as its `wght` axis, italic when slanted text was asked for. The run reader maps runs in it back to the requested font by the name CoreText reports, and names a fallback CoreText makes to a private `.SF` face as `systemUI` too. `ui-serif`, `ui-monospace`, and `ui-rounded` should be New York, SF Mono, and SF Pro Rounded, but CoreText has no public way to those designs (AppKit, UIKit, and SwiftUI reach them through descriptor designs), so they stand in with Times New Roman, Menlo, and Arial Rounded MT Bold.

### Depends on `DisplayList` and names fonts with its `Font`

`ResolvedFont` and everything shaped from it carry `DisplayList.Font`. Rejected: this package's own font reference with a documented one-to-one mapping. The mapping would have to change every time `DisplayList.Font` does, and until someone noticed, text would be measured with one font and drawn with another. `DisplayList` is plain data with no dependencies of its own, so the cost is one more package in Layout's graph. A file that imports this package and SwiftUI does not see two `Font`s unless it also imports `DisplayList`.

### The package is named `Typesetting`

A module named `Text` would hide SwiftUI's `Text` view in every file that imported both, and SwiftUI is the app's UI framework. `Typesetting` says what the package does (fonts, shaping, line breaking) and no type of that name exists in Foundation, SwiftUI, CoreText, or CoreGraphics (checked against the macOS 27.2 SDK's Swift interfaces; SwiftUI has `TypesettingLanguage`, which is a different name). Rejected: `TextShaping` (shaping is a third of it), `TextLayout` (reads as a layout mode, and Layout is another package), `Typography` (the craft, not the mechanism). Type names avoid the SDK's too: no `TextStyle` or `WritingDirection`, both of which SwiftUI or Foundation declare.
