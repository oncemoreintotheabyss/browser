# A font is a PostScript name or an identifier, plus size and variation axes

A glyph run must name its font without holding a `CTFont`, because the list is `Sendable`, `Codable` data that crosses packages and may cross processes.
`FontSource.installed(postScriptName:)` names a system face: the future Text package gets it from `CTFontCopyPostScriptName` and a rasterizer resolves it with `CTFontCreateWithName`.
`FontSource.loaded(identifier:)` names a font loaded from data (a web font): like an image, the bytes travel beside the list in a table the consumer is given, keyed by `FontIdentifier`.
`Font.variations` carries variable-font axis values, using the numeric axis tags CoreText uses, so a weight of 650 on a variable face survives the trip.

Limits, all known:

- Glyph identifiers only mean something in one exact font file.
  Producer and consumer must be on the same OS install, or the same font data.
  A display list with glyph runs is not portable between machines the way one with only rectangles is.
- The system UI font has a private PostScript name (it starts with a dot) that `CTFontCreateWithName` resolves only with a warning, so it is its own case, `FontSource.systemUI(isItalic:)`, made by its UI font type; its weight is the `wght` variation.
  Only the default design: CoreText has no public way to the serif, rounded, and monospaced designs (New York, SF Pro Rounded, SF Mono), which AppKit, UIKit, and SwiftUI reach through descriptor designs.
- Synthetic bold and oblique are two flags on `Font` (`syntheticBold`, `syntheticOblique`), set by whoever matched the font when the family has no such face; how much bolder and how slanted is the rasterizer's choice.
  They are optional in JSON, written only when true, so fonts from before them still read: an exception to "every key is required", for a pair of flags that are almost always off.
  No font matrix, no per-run font smoothing or hinting choice, no color-glyph palette selection, no vertical text flag.
  Add fields to `Font` or `GlyphRun` when Text needs them.
- No text content: the run cannot be searched, selected, or read aloud.
  That belongs to other trees (layout, accessibility), not to drawing.
- Rejected: a font descriptor dictionary (family, weight, traits).
  Matching it again in the rasterizer could pick a different face than shaping did, and then every glyph identifier is wrong.
