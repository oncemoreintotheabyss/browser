/// Measures text without fonts, the same on every machine, for tests.
///
/// Every font request is the one font `FixedWidth` at the requested size,
/// with the metrics of the Ahem test font: ascent 0.8 em, descent 0.2 em,
/// no line gap. Every user-perceived character is one glyph one em wide,
/// spaces included, except characters made only of default-ignorable code
/// points (a zero width space, a joiner), which have no glyph. A glyph's
/// identifier is the low 16 bits of its character's first scalar.
///
/// Everything else is the real thing: the bidirectional algorithm, line
/// breaking with CSS's tailorings, and fitting lines to a width. So `"ab
/// cd"` at 10 pixels in a width of 30 is two lines, `ab` and `cd`, each 20
/// wide with a 10-wide hanging space after the first.
///
/// The glyphs are drawn by nothing: no installed font is named `FixedWidth`.
public struct FixedWidthTextMeasurer: TextMeasuring {
  private let fontResolver = FixedWidthFontResolver()
  private let shaper = FixedWidthShaper()

  /// Creates a measurer.
  public init() {}

  public func lines(of paragraph: Paragraph, availableWidth: Double) -> [TextLine] {
    ParagraphTypesetter(fontResolver: fontResolver, shaper: shaper)
      .lines(of: paragraph, availableWidth: availableWidth)
  }

  public func metrics(of font: FontRequest) -> FontMetrics? {
    fontResolver.resolve(font).flatMap { shaper.metrics(of: $0) }
  }
}
