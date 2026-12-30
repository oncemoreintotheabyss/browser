/// What laying out math needs to know of a box, in CSS pixels: the size of its margin box around
/// the alphabetic baseline, and of the ink in it.
///
/// [MathML Core, section 2.2](https://w3c.github.io/mathml-core/#box-model)
public struct MathBox: Sendable, Equatable {
  public var inlineSize: Double

  /// How far the box reaches above its baseline.
  public var lineAscent: Double

  /// How far the box reaches below its baseline.
  public var lineDescent: Double

  /// How far what is painted reaches above the baseline.
  public var inkLineAscent: Double

  /// How far what is painted reaches below the baseline.
  public var inkLineDescent: Double

  /// How far the top of the box's slanted ink leans past its end. Zero for a box without one.
  public var italicCorrection: Double

  /// Whether the box is an operator, or built around one, drawn large, whose scripts lean with
  /// it: the `largeop` property.
  public var isLargeOperator: Bool

  /// The ink fills the box when its extents are left out.
  public init(
    inlineSize: Double, lineAscent: Double, lineDescent: Double, inkLineAscent: Double? = nil,
    inkLineDescent: Double? = nil, italicCorrection: Double = 0, isLargeOperator: Bool = false
  ) {
    self.inlineSize = inlineSize
    self.lineAscent = lineAscent
    self.lineDescent = lineDescent
    self.inkLineAscent = inkLineAscent ?? lineAscent
    self.inkLineDescent = inkLineDescent ?? lineDescent
    self.italicCorrection = italicCorrection
    self.isLargeOperator = isLargeOperator
  }
}
