# Typesetting

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

Text, between style and paint: which installed font a CSS font request means, what that font measures, which glyphs a string becomes and where they go, where a paragraph may break, and how it falls into lines for a given width. This is the one package that talks to CoreText for shaping and metrics. The plan calls the component "Text" (E9); see Decisions for the name.

Not here: drawing glyphs (Raster), deciding what text a box contains or where a line box goes (Layout), CSS parsing or the cascade (Style), loading web fonts from data (the seam is described below), hyphenation, justification, vertical writing, ruby, text decoration painting, selection, and editing.

## Contract

Exposed to other packages, all `Sendable` plain data unless noted:

- Fonts: `FontRequest` (the computed `font-family`, `font-weight`, `font-style`, `font-stretch`, `font-size`), `FontFamily`, `GenericFontFamily`, `FontStyle`, `ResolvedFont`, `FontMetrics`.
- `FontResolver`: `resolve(_:) -> ResolvedFont?` and `metrics(of:) -> FontMetrics?`. Stateless and `Sendable`.
- Shaping: `TextShaper` (`shape(_:font:direction:) -> [ShapedRun]`, `metrics(of:)`), `ShapedRun`, `ShapedGlyph`, `TextDirection`. `ShapedRun.glyphRun(origin:color:)` gives the display list's `GlyphRun`.

Consumed from other packages: `DisplayList` (`../DisplayList`), for `Font`, `FontSource`, `FontVariation`, `FontIdentifier`, `Point`, `Color`, `Glyph`, and `GlyphRun`. A font is named here exactly as a display list names it.

Rules every consumer can rely on:

- Lengths are CSS pixels. `y` grows downward wherever a position has one.
- Every offset into text (`ShapedGlyph.cluster`, `ShapedRun.range`) is a UTF-16 code unit offset into the string that was passed in.
- Glyphs and runs are in drawing order, left to right, whatever direction the text reads in. Glyph positions are relative to their run's origin on the baseline, which is what `DisplayList.GlyphRun` wants.
- A `ShapedRun` has one font. Text that needed a fallback font comes back as several runs.
- No CoreText, CoreGraphics, or CoreFoundation type appears in the public API.
- A `ResolvedFont` only names faces that `CTFontCreateWithName` finds again under the same PostScript name, which is the test Raster applies before drawing a glyph run.
- Nothing is synthesized: a request for bold or italic that no installed face satisfies resolves to the nearest real face, and `ResolvedFont` says what that face is.

### Web fonts

Not loaded yet. Two seams are in place. `FontCatalog` (internal) is what `FontResolver` asks for the faces of a family; a catalog that knows `@font-face` rules goes in front of `SystemFontCatalog`. `CoreTextFontFactory` (internal) is where a `FontSource.loaded` identifier will be looked up in a table of font data, as Raster's `FontResolver` already does.

## Conformance

Two Unicode algorithms have Unicode's own test files, fetched by `script/bootstrap` (pinned to Unicode 17.0.0 by checksum) into `Suites/ucd`. Each conformance test holds an allowed failure count that may only go down:

- `BidiCharacterConformanceTests`: `BidiCharacterTest.txt`, resolved levels and visual order. 91707 of 91707 pass.
- `LineBreakConformanceTests`: `LineBreakTest.txt`, where a line may and may not break. 19338 of 19338 pass.

When the fetched files' Unicode version is not the one the system's ICU implements, both tests only require 99% to pass: the character properties come from ICU and differ by version.

There is no upstream suite for font matching against an operating system's fonts. The tests are instead:

- `FontFaceMatcherTests`: the style matching step of the CSS font matching algorithm on made-up families, with exact expectations.
- `FontResolverTests`: resolution against fonts that ship with every macOS and iOS (Helvetica, Times, Times New Roman, Courier, Apple Color Emoji), and that every generic family resolves to a face a rasterizer can find by name.
- `FontMetricsTests`: how metrics relate to each other and to the font size. Exact values differ between OS versions and are not asserted.
- `TextShaperTests`: glyph counts, clusters, monotonic positions, forced direction, and that shaped glyph identifiers are the font's own for those letters.
- `FontFallbackTests`: runs split where a fallback font takes over, the request's later families come before the system's, and for eleven scripts every run is in a font a rasterizer can find by name.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### The bidirectional and line breaking algorithms are written here, over ICU's character properties

`BidiParagraph` and `BidiLineOrder` (UAX #9) and `LineBreakAnalysis` (UAX #14) are this package's own code. Only the character properties (Bidi_Class, paired brackets, Line_Break) come from the system's ICU through `u_charDirection` and `u_getIntPropertyValue` in `uchar.h`. Rejected: ICU's `ubidi` and `ubrk`, which the macOS and iOS SDKs do not ship headers for (the SDK's `unicode/` folder has `uchar.h` but not `ubidi.h` or `ubrk.h`), so using them would mean declaring private interfaces by hand. Rejected: CoreText's own bidi and `CTTypesetter`'s line breaks, which cannot be told CSS's `white-space`, `word-break`, `overflow-wrap`, or `line-break`, and which report neither levels per character nor break opportunities. Owning the algorithms also means CSS's tailorings sit on top of an untailored, conformance-tested core.

Rule LB1 resolves AI, SG, and XX to AL, SA to AL (CM for a mark), and CJ to NS, the defaults the conformance file assumes. The one tailoring the core offers is CJ as ID (`LineBreakUnitBuilder.treatsConditionalStartersAsNonstarters`), which CSS's `line-break: normal` and `loose` want. Known limit: SA (Thai, Lao, Khmer, Myanmar) gets no dictionary breaks, so a Thai sentence breaks only at spaces.

### A fallback font is named by its PostScript name, even when Raster cannot find it

When CoreText falls back to a font outside the request, the run's `Font` is made from that CoreText font: PostScript name, size, and variation axes. On macOS 27.2, shaping from Helvetica, every script tested (Hebrew, Arabic, Japanese, Chinese, Korean, Cyrillic, Greek, Devanagari, Thai, emoji, mathematical operators) falls back to a publicly named font, and `FontFallbackTests` holds that line. Should CoreText ever fall back to a private face (a name starting with a dot), the run still carries that name, and Raster, by its contract, draws nothing for it. Rejected: replacing such a run with one in a public font, which means doing fallback by hand for exactly the cases CoreText knows best. The fix belongs in `DisplayList.FontSource` (see the generic families decision).

A run in a font the request named gets the request's own `Font` value back, matched by PostScript name, so a font loaded from data will keep its `FontSource.loaded` identifier.

### Shaping is one `CTLine` per run, with direction forced by an override

`TextShaper.shape` makes an attributed string with two attributes, the font and `kCTWritingDirectionAttributeName` set to an override of the requested direction, and reads the glyph runs of the `CTLine` made from it. The override is what makes "one direction" true: without it CoreText runs the bidirectional algorithm itself, and its answer and this package's own (which Layout needs as levels, per character) would have to agree by luck. Rejected: `CTTypesetter` over the whole paragraph, which also breaks lines, but by CoreText's rules and not CSS's. Rejected: `CTFontGetGlyphsForCharacters` plus advances, as the display list's fixture was made: no ligatures, kerning, mark positioning, or complex scripts.

Known limits: a run is shaped without its neighbors, so Arabic joining does not carry across a run boundary that falls inside a word (it does not in practice: runs split at direction and script changes); no `letter-spacing`, `word-spacing`, `font-feature-settings`, `font-kerning`, or language tag yet (each is one more attribute on the string); a tab gets CoreText's default tab stops, not CSS's `tab-size`.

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

`system-ui`, `ui-sans-serif`, `ui-serif`, `ui-monospace`, and `ui-rounded` should be San Francisco and New York. Those faces have private PostScript names beginning with a dot (`.SFNS-Regular`), which `CTFontCreateWithName` refuses with a warning and answers with Times; they are only reachable through `CTFontCreateUIFontForLanguage` and friends, and `DisplayList.FontSource` has no case for that. Until it does, these five stand in with Helvetica Neue, Times New Roman, Menlo, and Arial Rounded MT Bold. What `DisplayList` needs is in the package's task report on issue 145: a `FontSource` case that names a system UI font by design (default, serif, monospaced, rounded) and weight.

### Depends on `DisplayList` and names fonts with its `Font`

`ResolvedFont` and everything shaped from it carry `DisplayList.Font`. Rejected: this package's own font reference with a documented one-to-one mapping. The mapping would have to change every time `DisplayList.Font` does, and until someone noticed, text would be measured with one font and drawn with another. `DisplayList` is plain data with no dependencies of its own, so the cost is one more package in Layout's graph. A file that imports this package and SwiftUI does not see two `Font`s unless it also imports `DisplayList`.

### The package is named `Typesetting`

A module named `Text` would hide SwiftUI's `Text` view in every file that imported both, and SwiftUI is the app's UI framework. `Typesetting` says what the package does (fonts, shaping, line breaking) and no type of that name exists in Foundation, SwiftUI, CoreText, or CoreGraphics (checked against the macOS 27.2 SDK's Swift interfaces; SwiftUI has `TypesettingLanguage`, which is a different name). Rejected: `TextShaping` (shaping is a third of it), `TextLayout` (reads as a layout mode, and Layout is another package), `Typography` (the craft, not the mechanism). Type names avoid the SDK's too: no `TextStyle` or `WritingDirection`, both of which SwiftUI or Foundation declare.
