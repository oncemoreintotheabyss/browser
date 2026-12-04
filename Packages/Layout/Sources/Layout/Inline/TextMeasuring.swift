import StyleOutput

// PROVISIONAL. This protocol stands in for the text measuring protocol the
// Typesetting package is to provide. When that lands, Layout depends on
// Typesetting, this file goes, and an adapter maps a computed style to
// Typesetting's `FontRequest`. See "Text measuring is provisional" in this
// package's AGENT.md.

/// The vertical metrics of a style's first available font, in CSS pixels.
///
/// [CSS 2, section 10.8.1](https://drafts.csswg.org/css2/#leading): "we use
/// A to mean that height (for a given font at a given size) and D the
/// depth."
public struct FontExtents: Sendable, Hashable {
  /// A: the height above the baseline.
  public var ascent: Double

  /// D: the depth below the baseline, as a positive number.
  public var descent: Double

  /// The extra space the font asks for between lines.
  public var lineGap: Double

  /// The height of a lowercase x above the baseline, for
  /// `vertical-align: middle`.
  public var xHeight: Double

  /// What `line-height: normal` comes to: ascent, descent, and line gap.
  public var normalLineHeight: Double { ascent + descent + lineGap }

  /// Creates font extents.
  public init(ascent: Double, descent: Double, lineGap: Double, xHeight: Double) {
    self.ascent = ascent
    self.descent = descent
    self.lineGap = lineGap
    self.xHeight = xHeight
  }
}

/// What Layout needs to know about text to lay it out: how tall a font is
/// and how wide a string is.
///
/// Provisional: see the comment at the top of this file.
public protocol TextMeasuring: Sendable {
  /// The extents of the first available font of `style`'s `font-family`,
  /// `font-weight`, `font-style`, `font-stretch`, and `font-size`.
  func extents(of style: ComputedStyle) -> FontExtents

  /// The advance width of `text` set in `style`'s font, on one line. The
  /// text holds no segment breaks or tabs.
  func width(of text: String, in style: ComputedStyle) -> Double
}
