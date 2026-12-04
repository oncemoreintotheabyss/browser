/// The font metrics the font-relative units need, as multiples of the font
/// size.
///
/// There are no fonts in the style stage yet, so these are the fallbacks
/// CSS Values 4, section 6.1.1, gives for when the metric is "impossible
/// or impractical to determine": `ex` is 0.5em, `ch` is 0.5em, `ic` is
/// 1em. For `cap` the fallback is "the font's ascent", which is itself a
/// font metric; 0.7em is used, close to the cap height of common Latin
/// faces. `lh` needs `line-height: normal` as a length, which depends on
/// the font too; 1.2 is used, the upper end of CSS 2, section 10.8.1: "We
/// recommend a used value for normal between 1.0 to 1.2". When Style can ask the text
/// system for the first available font, these become real metrics.
public struct FontMetrics: Sendable, Hashable {
  public var xHeight: Double
  public var capHeight: Double
  public var zeroAdvance: Double
  public var ideographAdvance: Double
  public var normalLineHeight: Double

  public init(
    xHeight: Double = 0.5,
    capHeight: Double = 0.7,
    zeroAdvance: Double = 0.5,
    ideographAdvance: Double = 1,
    normalLineHeight: Double = 1.2
  ) {
    self.xHeight = xHeight
    self.capHeight = capHeight
    self.zeroAdvance = zeroAdvance
    self.ideographAdvance = ideographAdvance
    self.normalLineHeight = normalLineHeight
  }

  public static let fallback = Self()
}
