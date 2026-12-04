/// The measurements of a font at a size that layout needs, in CSS pixels.
///
/// Distances are positive in the direction their name says: ``ascent`` is
/// how far the font rises above the baseline and ``descent`` how far it
/// drops below it.
public struct FontMetrics: Sendable, Hashable {
  /// The height above the baseline the font is designed to occupy.
  public var ascent: Double

  /// The depth below the baseline the font is designed to occupy. Positive.
  public var descent: Double

  /// The extra space the font asks for between two lines: its leading.
  public var lineGap: Double

  /// The height of a lowercase `x`. Half the font size for a font that
  /// does not say.
  public var xHeight: Double

  /// The height of a flat capital letter. The ascent for a font that does
  /// not say.
  public var capHeight: Double

  /// How far below the baseline the font places its underline, as the font
  /// itself says. Positive is downward.
  public var underlinePosition: Double

  /// How thick the font wants an underline to be.
  public var underlineThickness: Double

  /// The size of the font's em square in its own design units, which is
  /// what glyph outlines and tables are measured in. 1000 or 2048 for most
  /// fonts.
  public var unitsPerEm: Int

  /// Creates metrics.
  public init(
    ascent: Double,
    descent: Double,
    lineGap: Double,
    xHeight: Double,
    capHeight: Double,
    underlinePosition: Double,
    underlineThickness: Double,
    unitsPerEm: Int
  ) {
    self.ascent = ascent
    self.descent = descent
    self.lineGap = lineGap
    self.xHeight = xHeight
    self.capHeight = capHeight
    self.underlinePosition = underlinePosition
    self.underlineThickness = underlineThickness
    self.unitsPerEm = unitsPerEm
  }

  /// The used value of `line-height: normal`: ascent, descent, and line
  /// gap added together. CSS only asks for "a reasonable value based on
  /// the font"; this is the one CoreText and the other engines agree on.
  /// It is not rounded: snapping to pixels is layout's decision.
  public var normalLineHeight: Double {
    ascent + descent + lineGap
  }
}
