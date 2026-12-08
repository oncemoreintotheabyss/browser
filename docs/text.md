# Text

Fonts, shaping, bidirectional text, and line breaking. Package: `Typesetting`. Back to [the system map](SYSTEM.md).

## What works

- **Fonts.** CSS font matching (family lists, generic families, weight, style, stretch) over the system's installed fonts, and the metrics layout needs.
- **Shaping.** Glyphs, positions, ligatures, and kerning from CoreText, with fallback to another font for characters the chosen font lacks.
- **Bidirectional text.** The Unicode Bidirectional Algorithm, written in the package.
- **Line breaking.** The Unicode Line Breaking Algorithm with CSS Text's tailorings (`word-break`, `overflow-wrap`, `line-break`, `white-space` including `break-spaces`), and dictionary-based word breaks for Thai, Lao, Khmer, and Myanmar.
- **Paragraphs.** Breaking a whole inline formatting context into lines for a width: inline boxes with their padding, borders, and margins placed correctly in mixed-direction text, atomic inlines such as images and inline blocks, letter and word spacing, `tab-size`, and font features.
- **Words.** The word at an offset, for double-click selection, from the system's tokenizer.
- **A fake for tests.** `FixedWidthTextMeasurer` uses the Ahem test font's metrics, so layout tests get exact, machine-independent geometry.

## Conformance

| Suite                                        | Passing |  Total |
| -------------------------------------------- | ------: | -----: |
| Unicode `BidiCharacterTest.txt` (Unicode 17) |  91,707 | 91,707 |
| Unicode `LineBreakTest.txt` (Unicode 17)     |  19,338 | 19,338 |

## What does not work yet

- Letter and word spacing, `tab-size`, and `line-break` reach Typesetting from pages only once Style computes them (see [layout and paint](layout-and-paint.md)).
- Web fonts loaded from the network, hyphenation, justification, vertical writing, ruby.
- `unicode-bidi` on inline boxes, `font-kerning`, and language-specific shaping.
- The system UI fonts (`system-ui`, `ui-*`) use stand-ins, because the display list cannot name them yet.

## Decisions worth knowing

- **Bidi and line breaking are written in Swift**, over ICU's character properties. The SDK has no public headers for ICU's own bidi and line-breaking functions, and CoreText cannot apply CSS's rules.
- **First-fit line breaking**, as browsers do: no Knuth-Plass.
- **Inline box edges follow the box's own direction**, as CSS 2 says; one Writing Modes example suggests the parent's direction instead. Recorded in case browsers turn out to differ.
- **A CoreText quirk.** CoreText places a right-to-left line's trailing space at a negative position; found by drawing lines to a PNG, and corrected.

## Read more

- `Packages/Typesetting/AGENT.md`
- Issues 145, 184
