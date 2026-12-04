/// What CSS asks for when it asks for a font: the computed values of
/// `font-family`, `font-weight`, `font-style`, `font-stretch`, and
/// `font-size`.
///
/// A request is plain data. ``FontResolver`` turns it into installed faces.
public struct FontRequest: Sendable, Hashable {
  /// The family list, most wanted first. An empty list, or one in which no
  /// family is installed, resolves to the default family (see
  /// ``FontResolver``).
  public var families: [FontFamily]

  /// The weight, from 1 to 1000. 400 is normal and 700 is bold.
  public var weight: Double

  /// Upright or slanted.
  public var style: FontStyle

  /// The width as a percentage of normal. 100 is normal, 75 is condensed,
  /// 125 is expanded.
  public var stretch: Double

  /// The font size in CSS pixels: the height of the em square.
  public var size: Double

  /// Creates a request. Normal weight, style, and stretch unless given.
  public init(
    families: [FontFamily],
    weight: Double = 400,
    style: FontStyle = .normal,
    stretch: Double = 100,
    size: Double
  ) {
    self.families = families
    self.weight = weight
    self.style = style
    self.stretch = stretch
    self.size = size
  }
}
