import StyleOutput

/// An `mfrac` element's math content: a numerator over a denominator, with or without a bar.
///
/// `math-style: compact`, the style of math in a line of text, uses the font's smaller shifts and
/// gaps, and `normal` those of math displayed on its own.
///
/// [MathML Core, section 3.3.2](https://w3c.github.io/mathml-core/#fractions-mfrac)
public struct FractionLayout: Sendable, Equatable {
  /// The math content's box.
  public let content: MathBox
  public let numerator: MathPlacement
  public let denominator: MathPlacement

  /// How far the middle of the bar is above the baseline: the font's math axis, where a minus
  /// sign is. The bar is as wide as the element's content box.
  public let barRise: Double

  /// - Parameter lineThickness: The bar's thickness; at zero there is no bar, and the two are
  ///   placed as a stack.
  public init(
    numerator: MathBox, denominator: MathBox, lineThickness: Double, style: MathStyle,
    constants: MathConstants
  ) {
    let shifts =
      lineThickness > 0
      ? FractionShifts(
        aroundBar: lineThickness, numerator: numerator, denominator: denominator, style: style,
        constants: constants)
      : FractionShifts(
        stacking: numerator, over: denominator, style: style, constants: constants)
    let inlineSize = max(numerator.inlineSize, denominator.inlineSize)
    self.numerator = MathPlacement(
      inlineOffset: (inlineSize - numerator.inlineSize) / 2, baselineRise: shifts.rise)
    self.denominator = MathPlacement(
      inlineOffset: (inlineSize - denominator.inlineSize) / 2, baselineRise: -shifts.drop)
    barRise = constants[.axisHeight]

    var content = MathBox(
      around: [(numerator, self.numerator), (denominator, self.denominator)],
      inlineSize: inlineSize)
    if lineThickness > 0 {
      content.include(top: barRise + lineThickness / 2, bottom: barRise - lineThickness / 2)
    }
    content.lineDescent = max(content.lineDescent, 0)
    self.content = content
  }
}

extension MathBox {
  /// Makes room for a bar from `bottom` to `top`, each a distance above the baseline.
  fileprivate mutating func include(top: Double, bottom: Double) {
    lineAscent = max(lineAscent, top)
    inkLineAscent = max(inkLineAscent, top)
    lineDescent = max(lineDescent, -bottom)
    inkLineDescent = max(inkLineDescent, -bottom)
  }
}
